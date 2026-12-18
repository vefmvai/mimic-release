---
name: wildberries
description: Shop on Wildberries (wildberries.ru) using Mimic — search products, compare prices (with and without WB Wallet), ratings, reviews, sellers, sizes, and delivery dates, inspect the basket safely, add items on confirmation, and stop before placing orders or paying.
---

# Wildberries (`wildberries.ru`)

Search, compare, and add items to the basket on `wildberries.ru` at a calm human pace without placing orders or paying.

## Setup & Session Hygiene

- **Live profile (cookies + `localStorage`)**: Wildberries stores authentication in page storage (`localStorage`) as well as cookies (`mimic login import wildberries` transfers both on macOS; otherwise sign in manually in Mimic Browser).
- **Regional access (non-Russian IPs)**: Wildberries may open from abroad or may block/restrict non-Russian IPs. Always try as-is first. If blocked by country, check whether it is an IP/country restriction rather than a Mimic issue and tell the human honestly that a Russian IP address is required (Mimic does not embed a proxy; keeping normal profile timezone and languages is acceptable for Wildberries).
- **Tab isolation**: Pass `--agent <id>` (or `MIMIC_AGENT_ID`) and work only in your own `mimic tab` window. Keep any basket tab awaiting human action open with `mimic tab keep`.

## Search, Read & Compare

- **Search**: Open `https://www.wildberries.ru/catalog/0/search.aspx?search=<url-encoded-query>` via `mimic open`, or type into the search bar (`mimic fill @N "<query>"`, then `mimic key Enter`) at a calm human pace.
- **Read product details**: Open the product page (`mimic click` or `mimic open`) and read via `mimic text` and `mimic snap` (price with and without `WB Wallet`, rating, review count, seller name, available sizes, and delivery estimate). Wrap navigation or scrolling in passive `mimic listen "<url-fragment>" -- <command>` when structured payloads help — never send extra manual API requests from page JS.
- **Compare candidates**: Filter out zero-review/off-topic listings and compare real prices (`WB Wallet` vs regular), ratings, reviews, sellers, sizes, and delivery estimates. Never invent prices or specs.

## Adding to Cart

- Only add to cart after explicit human confirmation.
- Choose a required size/variant via `mimic click`, then click `Добавить в корзину` or `В корзину`.
- Open `https://www.wildberries.ru/lk/basket` and verify the item and size appear. **Never** remove, uncheck, or modify the human's existing basket items unless explicitly asked.

## Site-Specific Payment Guard (Level 3)

- **IMPORTANT — Basket hosts Checkout**: On Wildberries `https://www.wildberries.ru/lk/basket`, clicking `К оформлению` opens the checkout drawer directly on `/lk/basket` (no separate checkout URL), and clicking `Заказать`, `Оплатить`, or `Перейти к пополнению` commits the order or wallet top-up immediately. Stop right before it and hand over to the human.
- **ALLOWED**:
  - `Добавить в корзину` / `В корзину`
  - Opening `https://www.wildberries.ru/lk/basket` and clicking `К оформлению` ONLY to inspect delivery fee and final total in the checkout drawer
  - Viewing delivery estimate and selecting pickup point or payment method (including viewing `Оплата при получении` / `При получении` totals) when asked
- **FORBIDDEN (NEVER click or press Enter/Space, even for `При получении` / `Оплата при получении` / COD / WB Wallet)**:
  - `Заказать`
  - `Оплатить` / `Оплатить заказ` / `Оплатить при получении` / `Оплатить онлайн`
  - `Перейти к пополнению` (WB Wallet top-up/pay button on checkout)
  - `Оформить заказ`
  - `Подтвердить заказ`
  - `Купить сейчас` / `Купить в 1 клик`
- Stop right before `Заказать` / `Перейти к пополнению`, keep the tab with `mimic tab keep`, and hand over to the human. If Mimic's payment guard blocks a button, never bypass it.

## Captcha, Blocks & Login

- **Passwords & SMS/OTP codes**: Only the human enters passwords, phone verification codes, or scans QR codes. If sign-in is required, stop and run `mimic human` (or `mimic human --open` from terminal agents).
- **Captcha or traffic block**: Try `mimic captcha` once only for a simple checkbox; on puzzles, QR codes, or country/traffic blocks, stop immediately, do not retry quickly, and hand over with `mimic human`.
