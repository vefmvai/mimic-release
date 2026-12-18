---
name: ozon
description: Shop on Ozon (ozon.ru) using Mimic — search products, compare prices (with and without Ozon Card), ratings, reviews, sellers, and delivery dates, inspect the cart safely, add items on confirmation, and stop before placing orders or paying.
---

# Ozon (`ozon.ru`)

Search, compare, and add items to the cart on `ozon.ru` at a calm human pace without placing orders or paying.

## Setup & Session Hygiene

- **Live profile**: Use a signed-in live profile (`mimic login import ozon` on macOS or manual sign-in in Mimic Browser).
- **Regional access (non-Russian IPs)**: Ozon may open from abroad or may block non-Russian IPs (`Access Denied` / `Доступ ограничен` / endless antibot check). Always try as-is first. If blocked by region/country, check whether it is an IP/country block rather than a Mimic issue and tell the human honestly that a Russian IP address is required (Mimic never embeds proxies; keeping normal profile timezone and languages is acceptable for Ozon).
- **Tab isolation**: Pass `--agent <id>` (or `MIMIC_AGENT_ID`) and work only in your own `mimic tab` window. Keep any checkout/cart tab awaiting human action open with `mimic tab keep`.

## Search, Read & Compare

- **Search**: Open `https://www.ozon.ru/search/?text=<url-encoded-query>` via `mimic open`, or type into the search bar (`mimic fill @N "<query>"`, then `mimic key Enter`) at a calm human pace.
- **Read product details**: Open the product card (`mimic click` or `mimic open`) and read via `mimic text` and `mimic snap` (price with and without `Ozon Card`, rating, review count, seller name, and delivery date). When passive capture of the page's own requests helps, wrap navigation or scrolling in `mimic listen "<url-fragment>" -- <command>` — never send extra manual API requests from page JS.
- **Compare candidates**: Filter out zero-review/irrelevant results and compare real prices, Ozon Card vs standard price, ratings, reviews, sellers, and delivery estimates. Never invent prices or specs.

## Adding to Cart

- Only add to cart after explicit human confirmation.
- Select required variants (size, color, configuration) via `mimic click`, then click `В корзину` or `Добавить в корзину`.
- Open `https://www.ozon.ru/cart` and verify the item and variant appear. **Never** remove or modify the human's existing cart items unless explicitly asked.

## Site-Specific Payment Guard (Level 3)

- **ALLOWED**:
  - `В корзину` / `Добавить в корзину`
  - Opening `https://www.ozon.ru/cart`
  - Clicking `Перейти к оформлению` from `/cart` **only** to open `/gocheckout` or `/checkout` and inspect delivery cost and checkout total
  - Selecting a pickup point, delivery option, or payment method (including viewing `При получении` / `Оплата при получении` totals) when asked
- **FORBIDDEN (NEVER click or press Enter/Space, even for `При получении` / `Оплата при получении` / Ozon Card / SBP)**:
  - `Оплатить онлайн`
  - `Оплатить` / `Оплатить заказ` / `Оплатить при получении`
  - `Оформить заказ` (on `/gocheckout` / `/checkout` final step)
  - `Подтвердить заказ`
  - `Заказать`
  - `Купить в 1 клик` / `Купить сейчас`
- Stop at the checkout summary ("only ordering or paying is left"), keep the tab with `mimic tab keep`, and hand over to the human. If Mimic's payment guard blocks a button, never bypass it.

## Captcha, Blocks & Login

- **Phone, SMS & QR login**: Ozon uses phone/SMS or QR login. Only the human enters phone verification / SMS codes or passwords — stop and run `mimic human` (or `mimic human --open` from terminal agents) if sign-in is needed.
- **Captcha or traffic block**: Try `mimic captcha` once only for a simple checkbox; on puzzles, QR codes, or Access Denied / traffic blocks, stop immediately, do not retry quickly, and hand over with `mimic human`.
