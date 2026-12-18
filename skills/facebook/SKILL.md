---
name: facebook
description: Use Facebook (facebook.com) with Mimic — read feed and profile, publish posts ONLY when explicitly asked by the human, delete posts cleanly, and block paid boosts and Meta Ads.
---

# Facebook (`facebook.com`)

Read the feed and profile, publish posts when explicitly asked, and delete posts cleanly on `facebook.com` at a calm human pace without triggering paid boosts or ads.

## Hard Rule (Explicit Request Only)

- **NEVER** publish, comment, react, or send messages without an explicit request from the human.
- Mimic imposes no posting limits — social-network rules and pacing risks are the human's decision.

## Setup & Session Hygiene

- **Live profile**: Use a signed-in live profile (`mimic login import facebook` on macOS or manual sign-in in Mimic Browser / Orca).
- **Tab isolation**: Pass `--agent <id>` (or `MIMIC_AGENT_ID`), work only in your own `mimic tab` window, and close unneeded tabs when finished (`mimic tab close`).

## Reading Feed & Profile

- **Home feed**: Open `https://www.facebook.com/` via `mimic open`.
- **Own profile**: Click your profile link/name or open `https://www.facebook.com/me`.
- Read pages via `mimic text` and `mimic snap` with calm `mimic scroll down` pacing.

## Publishing a Post

1. Open your profile (or home feed) and click the post composer (`What's on your mind?` / `Что у вас нового?`) via `mimic snap` and `mimic click @N`.
2. Type the requested text via `mimic fill @N "<text>"`. If asked to attach a photo or video, attach it via `mimic upload @N <file>` and wait for upload readiness via `mimic wait` / `mimic job`.
3. Click `Post` / `Опубликовать`, verify the post appears on your profile/timeline via `mimic text` and `mimic snap`, and record its direct URL/permalink (from the post timestamp link).

## Deleting a Post

- Click the post's `...` menu (`Actions for this post` / `Действия с этой публикацией`), choose `Move to trash` / `Delete post` / `Переместить в корзину` / `Удалить публикацию`, confirm deletion, and verify via `mimic text` / `mimic snap` that the post is gone.
- **CRITICAL — Deletion Failure Reporting**: If deletion fails for any reason, **IMMEDIATELY** inform the human and give them the direct link/permalink to the post — never let a test post silently stay published.

## Media Download

- Use the `video-by-link` skill (`mimic video save "<url>"`) or open the post/video (`mimic open "<url>"`) and save with `mimic media save`.

## Paid Promotion Guard (Level 3 — Forbidden)

- **ALLOWED**: Normal free posting, media attachments, and deleting posts requested by the human.
- **FORBIDDEN (NEVER click or trigger via Enter/Space)**: `Boost post`, `Boost now`, `Promote`, `Publish ad`, `Продвигать публикацию`, `Продвинуть публикацию`, `Оплатить`, or any Meta Ads Manager (`adsmanager.facebook.com`) launch/billing button. Stop, keep the tab with `mimic tab keep`, and hand over to the human. Never bypass the guard.

## Login, Captcha & Blocks

- **Passwords, 2FA & SMS codes**: Never enter passwords or verification codes. If sign-in is required, stop and run `mimic human` (or `mimic human --open` from terminal agents).
- **Captcha & blocks**: Try `mimic captcha` once only for a simple checkbox; on security checks, puzzles, or rate blocks, stop immediately, do not retry quickly, and hand over with `mimic human`.
