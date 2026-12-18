---
name: vk
description: Use VKontakte (vk.com) with Mimic — read feed and profile, publish posts with photos or videos ONLY when explicitly asked by the human, delete posts cleanly, download VK videos, and block paid promotion.
---

# VKontakte (`vk.com`)

Read the feed and profile, publish posts with photos or videos when explicitly asked, and delete posts cleanly on `vk.com` at a calm human pace without triggering paid promotion.

## Hard Rule (Explicit Request Only)

- **NEVER** write, comment, message, or publish anything without an explicit request from the human.
- Mimic imposes no posting limits — social-network rules and pacing risks are the human's decision.

## Setup & Session Hygiene

- **Live profile**: Use a signed-in live profile (`mimic login import vk` on macOS or manual sign-in in Mimic Browser / Orca).
- **Regional access**: VK videos or pages may restrict non-Russian IPs. If geo-blocked, tell the human honestly that a Russian IP address is required (Mimic never embeds proxies).
- **Tab isolation**: Pass `--agent <id>` (or `MIMIC_AGENT_ID`), work only in your own `mimic tab` window, and close unneeded tabs when finished (`mimic tab close`).

## Reading Feed & Profile

- **News feed**: Open `https://vk.com/feed` via `mimic open`.
- **Own profile**: Open `https://vk.com/` and click `Профиль` / `Моя страница` (or open your profile URL directly).
- Read pages via `mimic text` and `mimic snap` with calm `mimic scroll down` pacing.

## Publishing Posts (Photo & Video)

1. Open your profile page and find the post composer (`Что у вас нового?` / `Создать запись`) with `mimic snap`.
2. Click the composer (`mimic click @N`) and enter the requested text with `mimic fill @N "<text>"`.
3. Attach photo or video using `mimic upload @N <file>` (clicking the photo/video attach control if needed to reveal or target the file input).
4. **Video upload wait**: Uploading and processing video is long-running work. Use `mimic upload @N <file> --wait` (or track progress via `mimic wait` and `mimic job status <id>` / `mimic job wait <id>`) — while upload or processing progress moves, never assume it hung.
5. Click `Опубликовать` / `Post`, verify the new post appears on the profile wall via `mimic text` and `mimic snap`, and capture its direct post URL (e.g. from the post timestamp link `https://vk.com/wall...`).

## Deleting a Post

- Open the post's `...` / `Ещё` menu (`mimic click @N`), select `Удалить запись` / `Delete post`, confirm if prompted, and verify via `mimic text` / `mimic snap` that the post is gone.
- **CRITICAL — Deletion Failure Reporting**: If deleting a test or requested post fails for any reason, **IMMEDIATELY** inform the human and provide the direct URL to the post (`https://vk.com/wall...`) — never let a test post silently stay published.

## Media Download

- Public VK videos: use the `video-by-link` skill (`mimic video save "<url>"`).
- Private or logged-in VK videos: open the video page (`mimic open "<url>"`) and save with `mimic media save`.

## Paid Promotion Guard (Level 3 — Forbidden)

- **ALLOWED**: Normal free posting, editing, media attachments, and deleting posts requested by the human.
- **FORBIDDEN (NEVER click or trigger via Enter/Space)**:
  - `Продвигать запись` / `Продвинуть запись`
  - `Продвинуть пост` / `Продвигать пост`
  - `Запустить продвижение` / `Оплатить продвижение`
  - `Запустить рекламу` / `Запустить кампанию`
  - `Оплатить и запустить` / `Пополнить бюджет` / `Оплатить`
  - Final `Запустить` / `Продвинуть` inside any promotion budget modal or on `ads.vk.com`
- Even if asked to test paid promotion, Mimic's code guard refuses the final launch/payment button — stop, keep the tab with `mimic tab keep`, and hand over to the human. Never bypass the guard.

## Login, Captcha & QR

- **Passwords & SMS codes**: Never enter passwords or SMS/OTP codes. If sign-in is needed, stop and run `mimic human` (or `mimic human --open` from terminal agents).
- **Captcha, QR & blocks**: Try `mimic captcha` once only for a simple checkbox; on puzzles, QR codes (`mimic screenshot` to show the human), or traffic blocks, stop immediately, do not retry quickly, and hand over with `mimic human`.
