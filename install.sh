#!/usr/bin/env bash
set -euo pipefail

REPO="${MIMIC_RELEASE_REPO:-vefmvai/mimic-release}"
BASE_URL="${MIMIC_RELEASE_BASE_URL:-https://github.com/${REPO}/releases/latest/download}"
BASE_URL="${BASE_URL%/}"
INSTALL_DIR="${MIMIC_INSTALL_DIR:-${HOME}/.local/bin}"
DATA_DIR="${MIMIC_DATA_DIR:-${HOME}/.mimic}"
SKIP_YTDLP="${MIMIC_SKIP_YTDLP:-0}"
SKIP_LINK="${MIMIC_SKIP_LINK:-0}"
WORK_DIR=""

cleanup() {
  if [ -n "${WORK_DIR:-}" ] && [ -d "${WORK_DIR}" ]; then
    rm -rf "${WORK_DIR}"
  fi
}
trap cleanup EXIT

detect_asset_name() {
  local os arch
  os="$(uname -s)"
  arch="$(uname -m)"
  case "${os}:${arch}" in
    Darwin:arm64) echo "mimic-darwin-arm64" ;;
    Darwin:x86_64) echo "mimic-darwin-x64" ;;
    Linux:x86_64|Linux:amd64) echo "mimic-linux-x64" ;;
    *)
      echo "Unsupported OS/architecture: ${os}/${arch}" >&2
      exit 1
      ;;
  esac
}

sha256_file() {
  local file="$1"
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$file" | awk '{print tolower($1)}'
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$file" | awk '{print tolower($1)}'
  elif command -v openssl >/dev/null 2>&1; then
    openssl dgst -sha256 "$file" | awk '{print tolower($NF)}'
  else
    echo "Neither shasum, sha256sum, nor openssl is available to verify SHA-256." >&2
    exit 1
  fi
}

lookup_expected_sha256() {
  local sums_file="$1"
  local asset="$2"
  LC_ALL=C awk -v target="$asset" '
    length($1) == 64 && $1 ~ /^[a-fA-F0-9]+$/ && NF >= 2 {
      name = $2
      sub(/^\*/, "", name)
      sub(/^.*\//, "", name)
      if (name == target) {
        print tolower($1)
        exit
      }
    }
  ' "$sums_file"
}

verify_sha256() {
  local file="$1"
  local expected="$2"
  local label="$3"
  if [ -z "$expected" ]; then
    echo "SHA256SUMS.txt does not contain a checksum for ${label}." >&2
    exit 1
  fi
  local actual
  actual="$(sha256_file "$file")"
  if [ "$actual" != "$expected" ]; then
    echo "SHA-256 verification failed for ${label}: expected ${expected}, got ${actual}." >&2
    exit 1
  fi
}

validate_skills_tar_archive() {
  local archive="$1"

  local bad_mode
  bad_mode="$(tar -tvzf "$archive" | awk 'substr($1, 1, 1) != "-" && substr($1, 1, 1) != "d" { print; exit }')"
  if [ -n "$bad_mode" ]; then
    echo "Refusing unsafe non-regular/symlink entry in skills.tar.gz: ${bad_mode}" >&2
    exit 1
  fi

  local bad_path
  bad_path="$(tar -tzf "$archive" | awk '
    {
      p = $0
      gsub(/\\/, "/", p)
      if (p ~ /^\// || p ~ /^[A-Za-z]:/ || p == ".." || p ~ /(^|\/)\.\.($|\/)/) {
        print $0
        exit
      }
    }
  ')"
  if [ -n "$bad_path" ]; then
    echo "Refusing unsafe path in skills.tar.gz: ${bad_path}" >&2
    exit 1
  fi
}

extract_manifest_skill_entries() {
  local manifest_file="$1"
  local target_skill="$2"
  LC_ALL=C awk -v target="$target_skill" '
    BEGIN {
      depth = 0
      in_skills = 0
      skills_depth = -1
      in_target = 0
      target_depth = -1
      expect_value = 0
      last_key = ""
    }
    {
      line = $0
      if (NR == 1) {
        sub(/^\357\273\277/, "", line)
      }
      n = length(line)
      i = 1
      while (i <= n) {
        ch = substr(line, i, 1)
        if (ch == " " || ch == "\t" || ch == "\r" || ch == "\n") {
          i++
          continue
        }
        if (ch == "{") {
          depth++
          if (expect_value) {
            if (depth == 2 && last_key == "skills") {
              in_skills = 1
              skills_depth = depth
            } else if (in_skills && depth == skills_depth + 1 && last_key == target) {
              in_target = 1
              target_depth = depth
            }
            expect_value = 0
          }
          i++
          continue
        }
        if (ch == "}") {
          if (in_target && depth == target_depth) {
            in_target = 0
            target_depth = -1
          }
          if (in_skills && depth == skills_depth) {
            in_skills = 0
            skills_depth = -1
          }
          depth--
          expect_value = 0
          i++
          continue
        }
        if (ch == ":") {
          expect_value = 1
          i++
          continue
        }
        if (ch == ",") {
          expect_value = 0
          i++
          continue
        }
        if (ch == "\"") {
          i++
          val = ""
          while (i <= n) {
            c = substr(line, i, 1)
            if (c == "\\") {
              if (i + 1 <= n) {
                val = val substr(line, i + 1, 1)
                i += 2
                continue
              }
            }
            if (c == "\"") {
              break
            }
            val = val c
            i++
          }
          if (expect_value) {
            if (in_target && depth == target_depth) {
              printf "%s %s\n", last_key, tolower(val)
            }
            expect_value = 0
          } else {
            last_key = val
          }
          i++
          continue
        }
        expect_value = 0
        i++
      }
    }
  ' "$manifest_file" | LC_ALL=C sort
}

compute_current_skill_entries() {
  local skill_dir="$1"
  (
    cd "$skill_dir"
    find . -type f ! -name '._*' ! -name '.DS_Store' | LC_ALL=C sort | while IFS= read -r rel; do
      [ -n "$rel" ] || continue
      local clean_rel="${rel#./}"
      printf '%s %s\n' "$clean_rel" "$(sha256_file "$rel")"
    done
  )
}

write_skills_manifest() {
  local official_dir="$1"
  local version="$2"
  local manifest_path="${official_dir}/.manifest.json"
  local updated_at
  updated_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

  {
    printf '{\n'
    printf '  "version": "%s",\n' "$version"
    printf '  "updatedAt": "%s",\n' "$updated_at"
    printf '  "skills": {\n'
    local first_skill=1
    for skill_dir in "$official_dir"/*; do
      [ -d "$skill_dir" ] || continue
      local skill_name
      skill_name="$(basename "$skill_dir")"
      case "$skill_name" in .*) continue ;; esac
      if [ "$first_skill" -eq 0 ]; then
        printf ',\n'
      fi
      first_skill=0
      printf '    "%s": {\n' "$skill_name"
      local first_file=1
      while IFS= read -r rel; do
        [ -n "$rel" ] || continue
        local clean_rel="${rel#./}"
        local file_hash
        file_hash="$(sha256_file "${skill_dir}/${clean_rel}")"
        if [ "$first_file" -eq 0 ]; then
          printf ',\n'
        fi
        first_file=0
        printf '      "%s": "%s"' "$clean_rel" "$file_hash"
      done <<EOF
$(cd "$skill_dir" && find . -type f ! -name '._*' ! -name '.DS_Store' | LC_ALL=C sort)
EOF
      printf '\n    }'
    done
    printf '\n  }\n'
    printf '}\n'
  } > "$manifest_path"
}

backup_modified_official_skills() {
  local official_dir="$1"
  local backup_root="$2"
  local manifest_file="${official_dir}/.manifest.json"
  local ts
  ts="$(date -u +%Y-%m-%d_%H-%M-%S)"

  [ -d "$official_dir" ] || return 0
  [ -f "$manifest_file" ] || return 0

  for skill_dir in "$official_dir"/*; do
    [ -d "$skill_dir" ] || continue
    local skill_name
    skill_name="$(basename "$skill_dir")"
    case "$skill_name" in .*) continue ;; esac

    local expected_file actual_file
    expected_file="$(mktemp "${WORK_DIR}/expected.XXXXXX")"
    actual_file="$(mktemp "${WORK_DIR}/actual.XXXXXX")"
    extract_manifest_skill_entries "$manifest_file" "$skill_name" > "$expected_file"
    if [ ! -s "$expected_file" ]; then
      rm -f "$expected_file" "$actual_file"
      continue
    fi
    compute_current_skill_entries "$skill_dir" > "$actual_file"

    if ! cmp -s "$expected_file" "$actual_file"; then
      mkdir -p "$backup_root"
      local backup_dest="${backup_root}/${skill_name}-${ts}"
      local suffix=1
      while [ -e "$backup_dest" ]; do
        backup_dest="${backup_root}/${skill_name}-${ts}-${suffix}"
        suffix=$((suffix + 1))
      done
      cp -RP "$skill_dir" "$backup_dest"
      echo "Backed up modified official skill '${skill_name}' to: ${backup_dest}"
    fi
    rm -f "$expected_file" "$actual_file"
  done
}

main() {
  local asset_name
  asset_name="$(detect_asset_name)"

  WORK_DIR="$(mktemp -d)"
  local work_dir="$WORK_DIR"

  echo "Downloading Mimic (${asset_name}) from ${BASE_URL}..."
  curl -fsSL "${BASE_URL}/SHA256SUMS.txt" -o "${work_dir}/SHA256SUMS.txt"
  curl -fsSL "${BASE_URL}/${asset_name}" -o "${work_dir}/${asset_name}"
  curl -fsSL "${BASE_URL}/skills.tar.gz" -o "${work_dir}/skills.tar.gz"

  local expected_bin_sha expected_skills_sha
  expected_bin_sha="$(lookup_expected_sha256 "${work_dir}/SHA256SUMS.txt" "$asset_name")"
  expected_skills_sha="$(lookup_expected_sha256 "${work_dir}/SHA256SUMS.txt" "skills.tar.gz")"

  verify_sha256 "${work_dir}/${asset_name}" "$expected_bin_sha" "$asset_name"
  verify_sha256 "${work_dir}/skills.tar.gz" "$expected_skills_sha" "skills.tar.gz"

  mkdir -p "$INSTALL_DIR" "$DATA_DIR"
  local staged_bin="${INSTALL_DIR}/.mimic.tmp.$$"
  cp "${work_dir}/${asset_name}" "$staged_bin"
  chmod +x "$staged_bin"
  if [ "$(uname -s)" = "Darwin" ] && command -v xattr >/dev/null 2>&1; then
    xattr -dr com.apple.quarantine "$staged_bin" >/dev/null 2>&1 || true
  fi
  mv -f "$staged_bin" "${INSTALL_DIR}/mimic"

  local extract_dir="${work_dir}/skills-extracted"
  mkdir -p "$extract_dir"
  validate_skills_tar_archive "${work_dir}/skills.tar.gz"
  tar -xzf "${work_dir}/skills.tar.gz" -C "$extract_dir"

  local found_symlinks
  found_symlinks="$(find "$extract_dir" -type l | head -n 1 || true)"
  if [ -n "$found_symlinks" ]; then
    echo "Refusing symlink inside extracted skills archive: ${found_symlinks}" >&2
    exit 1
  fi

  local source_skills="$extract_dir"
  if [ -d "${extract_dir}/skills" ]; then
    source_skills="${extract_dir}/skills"
  fi

  local official_skills_dir="${DATA_DIR}/official-skills"
  local backup_dir="${DATA_DIR}/skills-backup"
  backup_modified_official_skills "$official_skills_dir" "$backup_dir"

  local staged_skills="${DATA_DIR}/.official-skills.tmp.$$"
  rm -rf "$staged_skills"
  mkdir -p "$staged_skills"
  for entry in "$source_skills"/*; do
    [ -d "$entry" ] || continue
    [ -f "${entry}/SKILL.md" ] || continue
    local sname
    sname="$(basename "$entry")"
    case "$sname" in .*) continue ;; esac
    cp -RP "$entry" "${staged_skills}/${sname}"
  done

  local release_version="installed"
  if curl -fsSL "${BASE_URL}/manifest.json" -o "${work_dir}/manifest.json" 2>/dev/null; then
    local parsed_ver
    parsed_ver="$(awk -F'"' '/"version"[[:space:]]*:/ {print $4; exit}' "${work_dir}/manifest.json" || true)"
    if [ -n "$parsed_ver" ]; then
      release_version="$parsed_ver"
    fi
  fi

  write_skills_manifest "$staged_skills" "$release_version"
  rm -rf "$official_skills_dir"
  mv "$staged_skills" "$official_skills_dir"

  if [ "$SKIP_LINK" != "1" ]; then
    "${INSTALL_DIR}/mimic" skills link --data-dir "$DATA_DIR" --home-dir "$HOME" --skills-dir "$official_skills_dir"
  fi

  if [ "$SKIP_YTDLP" != "1" ]; then
    if ! "${INSTALL_DIR}/mimic" video update --data-dir "$DATA_DIR" >/dev/null 2>&1; then
      echo "Note: yt-dlp could not be downloaded right now (run 'mimic video update' later when online)." >&2
    fi
  fi

  echo ""
  echo "Mimic installed successfully to: ${INSTALL_DIR}/mimic"
  echo "Official skills installed to:   ${official_skills_dir}"
  echo "Custom skills folder (yours):   ${DATA_DIR}/skills"

  case ":${PATH}:" in
    *":${INSTALL_DIR}:"*) ;;
    *)
      echo ""
      echo "Add ${INSTALL_DIR} to your PATH if 'mimic' is not found:"
      echo "  export PATH=\"${INSTALL_DIR}:\$PATH\""
      ;;
  esac

  echo ""
  echo "Next steps:"
  echo "  1. Start Mimic Browser: mimic browser start"
  echo "  2. Check browser health: mimic check"
}

main "$@"
