---
name: self-repair
description: Diagnose and repair Mimic failures when the human says "broken, fix it" or "не работает, почини" using the action diary, screenshots, browser health checks, install mode detection, site skills, or a privacy-safe diagnostic report.
---

# Self-Repair

Use this workflow whenever a Mimic action stops working or the human asks to diagnose and fix a Mimic failure ("broken, fix it", "не работает, почини").

## 1. Gather Evidence

1. **Read the recent action diary**:
   ```bash
   mimic diary --limit 30
   ```
   Look at which command, step, and URL failed, stalled, or got blocked.
2. **Capture the current page if a browser tab is open**:
   ```bash
   mimic screenshot --agent <id>
   ```
   Pass the same `--agent <id>` used in the failing session (omit `--agent` only if the session used the `default` agent) so you capture the failing tab. Look at the screenshot to see what the website actually shows (layout changes, moved buttons, expired login, block/captcha, error banner).
3. **Check browser health and fingerprint alignment**:
   ```bash
   mimic check --no-auto-start
   ```
   If the browser is closed and the failure looks browser-related, run `mimic check`.

## 2. Check Install Mode

Always check whether Mimic is running from a live working project or a standalone release binary:

```bash
mimic report --inspect --json
```

- `mode: "project"` (`canEditCode: true`, `projectRoot` set): you are in Vasiliy's working source repository. Code repairs take effect immediately.
- `mode: "release"` (`canEditCode: false`): you are in a student's standalone installed release. **NEVER** try to edit or patch Mimic's binary or source code.

## 3. Decide Root Cause & Repair

### Case A: Site Knowledge Broke
The site moved a button, renamed a label, added a popup, or changed its flow, while Mimic's hands and browser still work.

- If `mode: "project"` and an official site skill exists, update `<projectRoot>/skills/<site>/SKILL.md` (or create/update the user's custom skill in `~/.mimic/skills/<site>/SKILL.md`).
- If `mode: "release"`, edit or create the user's custom skill in `~/.mimic/skills/<site>/SKILL.md`.
- Re-test the failing step on the site and explain clearly what changed.

### Case B: Hands or Browser Broke + `mode: "project"`
A Mimic command, CDP interaction, browser setup, or media/video tool failed in the working repository.

1. Repair the relevant source code inside `<projectRoot>`.
2. Run verification checks:
   ```bash
   npm run typecheck && npm run lint && npm test
   ```
3. Re-verify the failing scenario directly (edits take effect immediately).

### Case C: Hands or Browser Broke + `mode: "release"`
Mimic itself broke on a student's standalone release installation.

1. **NEVER** modify or patch Mimic code or binaries.
2. Generate a privacy-safe plain-text diagnostic report in `<Downloads>/Mimic`:
   ```bash
   mimic report --note "<short non-personal summary of what broke>"
   ```
   Add `--include-check` only if browser fingerprint/check results are relevant and the browser is running.
3. Read the generated `.txt` file to verify it contains **zero** personal data (no passwords, cookies, query tokens, typed text, page text, delivery addresses, or OS usernames).
4. Give the human the exact `.txt` file path so they can send it to Vasiliy.

## Hard Rules

- **Privacy in reports & notes**: NEVER put passwords, cookies, OTP/SMS codes, URL query parameters or tokens, typed text, page text, page titles, IP addresses, or OS usernames into `--note` or diagnostic summaries.
- **Payment & login guard**: NEVER bypass Mimic's payment/commitment guard, and NEVER enter passwords or SMS/verification codes.
