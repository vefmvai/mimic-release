$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$Repo = if ($env:MIMIC_RELEASE_REPO) { $env:MIMIC_RELEASE_REPO } else { "vefmvai/mimic-release" }
$BaseUrl = if ($env:MIMIC_RELEASE_BASE_URL) { $env:MIMIC_RELEASE_BASE_URL.TrimEnd("/") } else { "https://github.com/$Repo/releases/latest/download" }
$InstallDir = if ($env:MIMIC_INSTALL_DIR) { $env:MIMIC_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA "Mimic\bin" }
$DataDir = if ($env:MIMIC_DATA_DIR) { $env:MIMIC_DATA_DIR } else { Join-Path $env:USERPROFILE ".mimic" }
$SkipYtdlp = ($env:MIMIC_SKIP_YTDLP -eq "1")

function Get-ExpectedSha256 {
  param([string]$SumsPath, [string]$AssetName)
  foreach ($line in Get-Content -LiteralPath $SumsPath) {
    $trimmed = $line.Trim()
    if ($trimmed -match '^([a-fA-F0-9]{64})\s+\*?(.+)$') {
      $hash = $Matches[1].ToLowerInvariant()
      $name = Split-Path -Leaf $Matches[2].Trim()
      if ($name -eq $AssetName) {
        return $hash
      }
    }
  }
  return $null
}

function Assert-FileSha256 {
  param([string]$FilePath, [string]$ExpectedHash, [string]$Label)
  if (-not $ExpectedHash) {
    throw "SHA256SUMS.txt does not contain a checksum for $Label."
  }
  $actual = (Get-FileHash -LiteralPath $FilePath -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actual -ne $ExpectedHash) {
    throw "SHA-256 verification failed for ${Label}: expected $ExpectedHash, got $actual."
  }
}

function Get-DirectoryFileHashes {
  param([string]$DirPath)
  $map = @{}
  $rootResolved = (Resolve-Path -LiteralPath $DirPath).Path.TrimEnd('\', '/')
  Get-ChildItem -LiteralPath $DirPath -Recurse -File | Where-Object { $_.Name -ne ".DS_Store" -and -not $_.Name.StartsWith("._") } | Sort-Object FullName | ForEach-Object {
    $rel = $_.FullName.Substring($rootResolved.Length).TrimStart('\', '/').Replace('\', '/')
    $hash = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    $map[$rel] = $hash
  }
  return $map
}

function Compare-HashTables {
  param([hashtable]$Expected, [hashtable]$Actual)
  if ($Expected.Count -ne $Actual.Count) { return $false }
  foreach ($k in $Expected.Keys) {
    if (-not $Actual.ContainsKey($k)) { return $false }
    if ($Actual[$k] -ne $Expected[$k]) { return $false }
  }
  return $true
}

$workDir = Join-Path ([System.IO.Path]::GetTempPath()) ("mimic-install-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

try {
  $assetName = "mimic-win32-x64.exe"
  $sumsPath = Join-Path $workDir "SHA256SUMS.txt"
  $binDownload = Join-Path $workDir $assetName
  $skillsZip = Join-Path $workDir "skills.zip"

  Write-Host "Downloading Mimic ($assetName) from $BaseUrl..."
  Invoke-WebRequest -UseBasicParsing -Uri "$BaseUrl/SHA256SUMS.txt" -OutFile $sumsPath
  Invoke-WebRequest -UseBasicParsing -Uri "$BaseUrl/$assetName" -OutFile $binDownload
  Invoke-WebRequest -UseBasicParsing -Uri "$BaseUrl/skills.zip" -OutFile $skillsZip

  Assert-FileSha256 -FilePath $binDownload -ExpectedHash (Get-ExpectedSha256 -SumsPath $sumsPath -AssetName $assetName) -Label $assetName
  Assert-FileSha256 -FilePath $skillsZip -ExpectedHash (Get-ExpectedSha256 -SumsPath $sumsPath -AssetName "skills.zip") -Label "skills.zip"

  New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
  New-Item -ItemType Directory -Path $DataDir -Force | Out-Null

  $targetExe = Join-Path $InstallDir "mimic.exe"
  $stagedExe = Join-Path $InstallDir ("mimic.exe.new." + $PID)
  $oldExe = Join-Path $InstallDir "mimic.exe.old"

  Copy-Item -LiteralPath $binDownload -Destination $stagedExe -Force
  if (Test-Path -LiteralPath $targetExe) {
    if (Test-Path -LiteralPath $oldExe) {
      try { Remove-Item -LiteralPath $oldExe -Force } catch { $oldExe = Join-Path $InstallDir ("mimic.exe.old." + [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()) }
    }
    Move-Item -LiteralPath $targetExe -Destination $oldExe -Force
  }
  try {
    Move-Item -LiteralPath $stagedExe -Destination $targetExe -Force
  } catch {
    if (Test-Path -LiteralPath $stagedExe) {
      Remove-Item -LiteralPath $stagedExe -Force -ErrorAction SilentlyContinue
    }
    if ((Test-Path -LiteralPath $oldExe) -and -not (Test-Path -LiteralPath $targetExe)) {
      Move-Item -LiteralPath $oldExe -Destination $targetExe -Force
    }
    throw
  }
  if (Test-Path -LiteralPath $oldExe) {
    try { Remove-Item -LiteralPath $oldExe -Force } catch {}
  }

  # Add InstallDir to User PATH without Admin rights.
  $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
  $pathEntries = if ($userPath) { @($userPath.Split(";") | Where-Object { $_ -and $_.Trim() -ne "" }) } else { @() }
  $alreadyOnPath = $false
  foreach ($entry in $pathEntries) {
    if ($entry.TrimEnd('\') -ieq $InstallDir.TrimEnd('\')) {
      $alreadyOnPath = $true
      break
    }
  }
  if (-not $alreadyOnPath) {
    $newUserPath = ($pathEntries + $InstallDir) -join ";"
    [Environment]::SetEnvironmentVariable("Path", $newUserPath, "User")
    $env:Path = if ($env:Path) { "$($env:Path.TrimEnd(';'));$InstallDir" } else { $InstallDir }
  }

  # Validate zip entries against zip-slip (drive letters, leading slashes, .., canonical containment) before extracting.
  $extractDir = Join-Path $workDir "skills-extracted"
  $extractFull = [System.IO.Path]::GetFullPath($extractDir).TrimEnd('\', '/')
  $extractPrefix = $extractFull + [System.IO.Path]::DirectorySeparatorChar

  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $zip = [System.IO.Compression.ZipFile]::OpenRead($skillsZip)
  try {
    foreach ($entry in $zip.Entries) {
      $rawName = $entry.FullName
      if ($rawName.StartsWith('/') -or $rawName.StartsWith('\') -or $rawName -match '^[A-Za-z]:' -or $rawName -match '(^|[\\/])\.\.([\\/]|$)') {
        throw "Refusing unsafe zip entry: $rawName"
      }
      if (-not $rawName) { continue }
      $destFull = [System.IO.Path]::GetFullPath((Join-Path $extractFull $rawName))
      if (-not ($destFull.Equals($extractFull, [System.StringComparison]::OrdinalIgnoreCase) -or $destFull.StartsWith($extractPrefix, [System.StringComparison]::OrdinalIgnoreCase))) {
        throw "Refusing escaping zip entry: $rawName"
      }
    }
  } finally {
    $zip.Dispose()
  }

  Expand-Archive -LiteralPath $skillsZip -DestinationPath $extractDir -Force
  $sourceSkills = if (Test-Path -LiteralPath (Join-Path $extractDir "skills")) { Join-Path $extractDir "skills" } else { $extractDir }

  $officialSkillsDir = Join-Path $DataDir "official-skills"
  $manifestPath = Join-Path $officialSkillsDir ".manifest.json"
  $backupRoot = Join-Path $DataDir "skills-backup"
  $timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-dd_HH-mm-ss")

  if ((Test-Path -LiteralPath $officialSkillsDir) -and (Test-Path -LiteralPath $manifestPath)) {
    try {
      $prevManifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
      foreach ($dir in Get-ChildItem -LiteralPath $officialSkillsDir -Directory) {
        if ($dir.Name.StartsWith(".")) { continue }
        $prevProp = $prevManifest.skills.PSObject.Properties[$dir.Name]
        if ($null -eq $prevProp) { continue }
        $expectedMap = @{}
        foreach ($p in $prevProp.Value.PSObject.Properties) {
          $expectedMap[$p.Name] = [string]$p.Value
        }
        $actualMap = Get-DirectoryFileHashes -DirPath $dir.FullName
        if (-not (Compare-HashTables -Expected $expectedMap -Actual $actualMap)) {
          New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
          $backupDest = Join-Path $backupRoot ($dir.Name + "-" + $timestamp)
          $suffix = 1
          while (Test-Path -LiteralPath $backupDest) {
            $backupDest = Join-Path $backupRoot ($dir.Name + "-" + $timestamp + "-" + $suffix)
            $suffix++
          }
          Copy-Item -LiteralPath $dir.FullName -Destination $backupDest -Recurse -Force
          Write-Host "Backed up modified official skill '$($dir.Name)' to: $backupDest"
        }
      }
    } catch {
      Write-Warning "Could not inspect previous official skills manifest: $_"
    }
  }

  $stagedSkills = Join-Path $DataDir (".official-skills.tmp." + $PID)
  if (Test-Path -LiteralPath $stagedSkills) { Remove-Item -LiteralPath $stagedSkills -Recurse -Force }
  New-Item -ItemType Directory -Path $stagedSkills -Force | Out-Null

  $newSkillsManifestMap = @{}
  foreach ($dir in Get-ChildItem -LiteralPath $sourceSkills -Directory) {
    if ($dir.Name.StartsWith(".")) { continue }
    if (-not (Test-Path -LiteralPath (Join-Path $dir.FullName "SKILL.md"))) { continue }
    $dest = Join-Path $stagedSkills $dir.Name
    Copy-Item -LiteralPath $dir.FullName -Destination $dest -Recurse -Force
    $newSkillsManifestMap[$dir.Name] = Get-DirectoryFileHashes -DirPath $dest
  }

  $releaseVersion = "installed"
  try {
    $manifestResp = Invoke-WebRequest -UseBasicParsing -Uri "$BaseUrl/manifest.json"
    $remoteManifest = $manifestResp.Content | ConvertFrom-Json
    if ($remoteManifest.version) { $releaseVersion = [string]$remoteManifest.version }
  } catch {}

  $newManifestObj = @{
    version = $releaseVersion
    updatedAt = (Get-Date).ToUniversalTime().ToString("o")
    skills = $newSkillsManifestMap
  }
  $manifestJson = $newManifestObj | ConvertTo-Json -Depth 6
  [System.IO.File]::WriteAllText((Join-Path $stagedSkills ".manifest.json"), $manifestJson, [System.Text.UTF8Encoding]::new($false))

  if (Test-Path -LiteralPath $officialSkillsDir) {
    Remove-Item -LiteralPath $officialSkillsDir -Recurse -Force
  }
  Move-Item -LiteralPath $stagedSkills -Destination $officialSkillsDir -Force

  & $targetExe skills link --data-dir $DataDir --home-dir $env:USERPROFILE --skills-dir $officialSkillsDir
  if ($LASTEXITCODE -ne 0) {
    throw "mimic skills link failed with exit code $LASTEXITCODE."
  }

  if (-not $SkipYtdlp) {
    try {
      & $targetExe video update --data-dir $DataDir | Out-Null
      if ($LASTEXITCODE -ne 0) {
        Write-Warning "yt-dlp could not be downloaded right now (exit code $LASTEXITCODE; run 'mimic video update' later when online)."
      }
    } catch {
      Write-Warning "yt-dlp could not be downloaded right now (run 'mimic video update' later when online)."
    }
  }

  Write-Host ""
  Write-Host "Mimic installed successfully to: $targetExe"
  Write-Host "Official skills installed to:   $officialSkillsDir"
  Write-Host "Custom skills folder (yours):   $(Join-Path $DataDir 'skills')"
  Write-Host ""
  Write-Host "Next steps:"
  Write-Host "  1. Open a new PowerShell window if 'mimic' is not yet recognized."
  Write-Host "  2. Start Mimic Browser: mimic browser start"
  Write-Host "  3. Check browser health: mimic check"
} finally {
  if (Test-Path -LiteralPath $workDir) {
    Remove-Item -LiteralPath $workDir -Recurse -Force -ErrorAction SilentlyContinue
  }
}
