---
name: chatgpt-images
description: Generate and edit images in ChatGPT (chatgpt.com) using Mimic — with text prompts, reference photos uploaded one by one, and follow-up edits in an existing chat.
---

# ChatGPT Images (`chatgpt.com`)

Generate new images or edit existing ones in ChatGPT using `mimic image generate` over Mimic's human-like browser hands in either Mimic Browser or Orca.

## Generating a New Image

- **Short prompt**:
  ```bash
  mimic image generate --prompt "Warm editorial portrait of a potter in a sunlit workshop, 35mm film" --agent my-agent --json
  ```
- **Long, multiline, or quoted prompt**: Write the prompt to a UTF-8 file and pass `--prompt-file <path>` (preserves line breaks via `Shift+Enter` without prematurely submitting).
- **Save location**:
  - By default, saves into `<Downloads>/Mimic` with the real detected format extension (`.png`, `.jpg`, or `.webp`) and non-clobbering `-1`, `-2` suffixes. Optional `--subfolder <dir>`, `--name <stem>`, and `--dir <path>` are supported.
  - For scripts needing a fixed target path, pass `--out <file>` (mutually exclusive with `--subfolder`, `--name`, `--dir`; converts WebP/JPEG/PNG automatically to match `.png`, `.jpg`, `.jpeg`, or `.webp`).
- Always report both the saved `filePath` and the returned `chatUrl` to the human.

## Reference Photos & Editing in an Existing Chat

- **Reference photos (`--image`)**: Pass `--image <path>` multiple times (once per file). Mimic uploads each photo individually in order and verifies UI attachment confirmation before typing the prompt.
  ```bash
  mimic image generate \
    --image ./ref-face.png \
    --image ./ref-outfit.jpg \
    --prompt-file ./scene-prompt.txt \
    --agent my-agent --json
  ```
- **Follow-up edit in the same chat (`--chat`)**: Pass `--chat "<chatUrl>"` (with or without new `--image` files). Mimic waits for conversation history to load, snapshots existing images, and waits for the **new** generated image instead of returning an older one.
  ```bash
  mimic image generate \
    --chat "https://chatgpt.com/c/..." \
    --prompt "Make the background brighter and remove the lamp on the left" \
    --agent my-agent --json
  ```

## Background Jobs, `--wait`, and External Browsers

- **Default background handoff**: `mimic image generate` waits up to `--foreground-ms 45000` (45 s). If generation is still running, it returns `{ ok: true, status: "in_progress", jobId, step }`. Monitor or cancel with:
  ```bash
  mimic job status <jobId> --json
  mimic job wait <jobId> --json
  mimic job cancel <jobId>
  ```
- **Blocking mode (`--wait`)**: Pass `--wait` (or `--foreground-ms 0`) when a script needs a single blocking process that exits `0` only after the file is saved. (`--wait` and `--background` cannot be combined.)
- **Engine & external CDP**: Uses Mimic Browser (`--mimic`) or Orca (`--orca`) automatically depending on session context, or pass `--cdp-url <url>` / `--port <port>` (`--no-auto-start` disables auto-starting Mimic Browser).
- **Tab isolation**: Every run opens an isolated temporary tab, enables background focus emulation without calling `Page.bringToFront`, and closes only its temporary tab in cleanup (unless `--keep-tab` is set or human intervention is needed).

## Handling Errors & Human Handoff

- `not_logged_in`: ChatGPT is in guest mode or requires sign-in. Stop, leave the kept tab open, and ask the human to sign in manually in Mimic Browser or Orca (on macOS, Chrome logins can be imported once via `mimic login import chatgpt`), then retry.
- `captcha_required`: Cloudflare or human verification appeared. Stop, do not hammer retries, and hand over to the human (`mimic human`).
- `rate_limited`: ChatGPT image generation quota reached — report the wait message and stop rather than retrying immediately.
- `policy_refused` / `no_image_generated`: ChatGPT replied without producing an image (content policy refusal or text-only response); adjust the prompt and retry only if appropriate.
- `chat_not_found`, `upload_failed`, `draft_mismatch`, `payment_blocked`, `browser_not_running`, `hung`, `cancelled`, `timeout`, `invalid_args`.

## Hard Safety Rules

- **NEVER** click `Get Plus`, `Upgrade to Plus`, `Get Pro`, `Get Go`, `Upgrade plan`, or any billing/subscription button (`payment_blocked`).
- **NEVER** enter passwords or SMS/verification codes.
- **NEVER** print or expose signed CDN image URLs (`oaiusercontent.com`, `estuary/content?...`) in user messages, logs, or reports.
