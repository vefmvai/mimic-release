---
name: video-by-link
description: Download videos, reels, shorts, photos, or audio by URL from YouTube, Instagram, TikTok, VK, Rutube, and other websites into Downloads/Mimic. Use when the human shares a link and asks to download, save, or extract video, audio, a reel, or a playlist.
---

# Video by Link

Download videos, reels, carousels, and audio into `<Downloads>/Mimic` using `mimic video`.

## Priority Order

1. **YouTube, TikTok, VK, Rutube, and 1000+ other sites (`yt-dlp` via `mimic video save`)**
   ```bash
   mimic video save "<url>"
   ```
   - YouTube videos & Shorts: downloads up to 1080p MP4 by default (`bv*[height<=1080]+ba/b`). Pass `--best` for maximum resolution if requested, or `--audio-only` for MP3 audio.
   - TikTok, VK, Rutube, and generic sites: `mimic video save "<url>"` handles them directly without reading cookies from any regular browser.

2. **Instagram (Reels, Posts, Carousels)**
   ```bash
   mimic video save "<url>"
   ```
   - `yt-dlp` cannot download Instagram without login. `mimic video save` automatically opens `/reel/`, `/reels/`, `/p/`, or `/tv/` URLs in Mimic Browser (using the human's Mimic Browser login), extracts media metadata from page JSON, checks video/audio tracks, and saves all carousel items (`-1`, `-2`, ...).
   - If Instagram asks to log in: stop and ask the human to sign in inside Mimic Browser, then retry.
   - For Instagram Stories or Highlights (or if post extraction fails): open the link in Mimic Browser (`mimic open "<url>"`) and save using `mimic media save`.

3. **Fallback (`mimic media save`)**
   - If `yt-dlp` reports `Unsupported URL` or requires site login (e.g., private VK videos), open the page in Mimic Browser (`mimic open "<url>"`) and run `mimic media save`.

## Where Files Go & Reporting

- All files save to `<Downloads>/Mimic` (never overwriting existing files; duplicates get `-1`, `-2`, ...).
- Use `--subfolder <path>` and `--name <filename>` when the human asks for a specific folder or name.
- Mimic verifies every saved video with `ffmpeg -i` and reports video/audio track presence, duration, file size, and full path.
- Always tell the human the full file path, title/author, duration, track status (video + sound), and file size.

## Playlists

- Inspect entries first: `mimic video playlist "<url>" --list`
- Download sequentially one video at a time with calm human pacing:
  ```bash
  mimic video playlist "<url>"
  ```
- Respect the human's chosen pause mode when specified (pass `--pause-sec <seconds>` for fixed pauses, or pace items one by one using `mimic video save` when randomized multi-minute pauses are requested).
- Long videos and playlists automatically integrate with the Mimic background helper (`--background` / `mimic job status <id>`).

## Updating Broken or Outdated `yt-dlp`

Sites change frequently. If `yt-dlp` fails with an extractor error, signature error, or bot check:
```bash
mimic video update
```
Then retry `mimic video save "<url>"` (or pass `--auto-update`).

## Geo-Blocked Content (VK, Rutube, Regional Sites)

If a site fails with "not available in your country" / geo-restriction:
- Tell the human honestly that a regional IP address (for example, a Russian IP for VK or Rutube) is required.
- Do not hardcode or assume any personal proxy server. Only pass `--proxy <url>` if the human explicitly provides their own proxy.

## "Download and Transcribe"

Mimic's job is to download the video or audio file and report its saved path. Once saved, transcribe the local file afterwards using your own transcription tools.

## Hard Rules

- **NEVER** use `--cookies-from-browser` or read cookies/keychains from Chrome, Safari, or any regular browser.
- **NEVER** use paid scraping or download services (Apify, etc.).
- **NEVER** enter passwords or SMS codes — ask the human to log in inside Mimic Browser.
- **NEVER** upload, publish, or share downloaded files anywhere; only save them locally.
- **Refuse honestly** on DRM-protected streaming services (Netflix, Spotify, paid DRM courses) — Mimic does not bypass copy protection.
