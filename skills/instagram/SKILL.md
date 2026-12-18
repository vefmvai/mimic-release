---
name: instagram
description: Use Instagram (instagram.com) with Mimic — read feed and profile, publish photo posts ONLY when explicitly asked by the human, delete posts cleanly, download reels/posts/carousels, and block paid boosts.
---

# Instagram (`instagram.com`)

Read the feed and profile, publish photo posts when explicitly asked, delete posts cleanly, and save reels/posts/carousels on `instagram.com` at a calm human pace without triggering paid promotion.

## Hard Rule (Explicit Request Only)

- **NEVER** publish, comment, react, or send DMs without an explicit request from the human.
- Mimic imposes no posting limits — social-network rules and pacing risks are the human's decision.

## Setup & Session Hygiene

- **Live profile**: Use a signed-in live profile (`mimic login import instagram` on macOS or manual sign-in in Mimic Browser / Orca).
- **Tab isolation**: Pass `--agent <id>` (or `MIMIC_AGENT_ID`), work only in your own `mimic tab` window, and close unneeded tabs when finished (`mimic tab close`).

## Reading Feed & Profile

- **Home feed**: Open `https://www.instagram.com/` via `mimic open`.
- **Profile**: Open `https://www.instagram.com/<username>/` or click `Профиль` / `Profile` in the navigation sidebar.
- Read pages via `mimic text` and `mimic snap` with calm `mimic scroll down` pacing.

## Publishing a Photo Post

1. Click `Create` / `Создать` (`+` nav item) via `mimic click @N`; choose `Post` / `Публикация` if a menu appears.
2. Upload the photo via `mimic upload @N <file>` targeting `Select from computer` / `Выбрать на компьютере` (or the file input ref from `mimic snap`).
3. Step through crop and filters by clicking `Next` / `Далее` twice via `mimic click @N` and `mimic wait`.
4. If a caption was requested, type it into `Write a caption...` / `Добавьте подпись...` using `mimic fill @N "<caption>"`.
5. Click `Share` / `Поделиться` and wait (`mimic wait`) for `"Your post has been shared"` / `"Публикация размещена"`.
6. Open your profile (`Профиль` / `Profile`), verify the new post appears, open it if needed, and record its direct `/p/<CODE>/` URL (`https://www.instagram.com/p/<CODE>/`).

## Deleting a Post

- Open the post (`/p/<CODE>/`), click `...` (`More options` / `Другие параметры`), click `Delete` / `Удалить`, confirm `Delete` / `Удалить`, and verify via `mimic text` / `mimic snap` on the profile that the post is gone.
- **CRITICAL — Deletion Failure Reporting**: If deletion fails for any reason, **IMMEDIATELY** inform the human and give them the direct `/p/<CODE>/` URL (`https://www.instagram.com/p/<CODE>/`) — never let a test post silently stay published.

## Downloading Reels, Posts & Carousels

- **Reels, posts & carousels**: Use the `video-by-link` skill (`mimic video save "<url>"`).
- **Stories & highlights** (or if post extraction fails): Open the page (`mimic open "<url>"`) and run `mimic media save`.

## Paid Promotion Guard (Level 3 — Forbidden)

- **ALLOWED**: Normal free posting, editing captions, and deleting posts requested by the human.
- **FORBIDDEN (NEVER click or trigger via Enter/Space)**: `Boost post`, `Boost reel`, `Boost now`, `Promote`, `Продвигать`, `Продвинуть публикацию`, or any ad payment/launch button. Stop, keep the tab with `mimic tab keep`, and hand over to the human. Never bypass the guard.

## Login, Captcha & Blocks

- **Passwords, 2FA & SMS codes**: Never enter passwords or verification codes. If sign-in is required, stop and run `mimic human` (or `mimic human --open` from terminal agents).
- **Captcha & blocks**: Try `mimic captcha` once only for a simple checkbox; on puzzles, selfie/security challenges, or rate blocks, stop immediately, do not retry quickly, and hand over with `mimic human`.
