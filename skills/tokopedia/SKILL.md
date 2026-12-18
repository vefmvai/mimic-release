---
name: tokopedia
description: Shop on Tokopedia Indonesia (tokopedia.com) using Mimic — search products, compare prices/ratings/sold counts/shop tiers, add to cart on confirmation, inspect cart/shipment totals, and stop before placing orders or paying.
---

# Tokopedia (`tokopedia.com`)

Search, compare, and add items to the cart on `tokopedia.com` at a calm human pace without placing orders or paying.

## Setup & Session Hygiene

- **Live profile & Indonesia fingerprint**: Use a signed-in live profile (`mimic login import tokopedia` on macOS or manual sign-in in Mimic Browser) with Indonesia languages and a timezone matching your exit IP (`mimic identity set --timezone Asia/Makassar --languages id-ID,en-US`), verified via `mimic check`. If Mimic Browser is already running after changing identity, restart it (`mimic browser stop && mimic browser start`).
- **Tab isolation**: Pass `--agent <id>` (or `MIMIC_AGENT_ID`) and work only in your own `mimic tab` window. Leave any cart/checkout tab awaiting human action open with `mimic tab keep`.

## Search, Read & Compare

- **Search**: Open `https://www.tokopedia.com/search?q=<url-encoded-query>` via `mimic open`, or type into the search bar (`mimic fill @N "<query>"`, then `mimic key Enter`) at a calm human pace.
- **Read product details**: Use `mimic text` and `mimic snap`. When structured GraphQL product or review payloads help, wrap navigation or scrolling in passive `mimic listen "gql.tokopedia.com" -- <command>` — never send extra manual API requests from page JS.
- **Compare candidates**: Evaluate price (IDR), rating, sold count (`Terjual`), shop tier (`Official Store` / `Mall` / `Power Merchant Pro`), and delivery estimate. Filter out zero-sales/zero-review listings and off-topic results; never invent prices or specs.

## Adding to Cart

- Only add to cart after explicit human confirmation.
- Select required variants (color, size, edition) via `mimic click`, set quantity if requested, and click `+ Keranjang` / `Tambah ke Keranjang` / `Add to Cart`.
- Open `https://www.tokopedia.com/cart` and verify the item and variant appear. **Never** remove or modify the human's existing cart items unless explicitly asked.

## Site-Specific Payment Guard (Level 3)

- **ALLOWED**:
  - `+ Keranjang` / `Tambah ke Keranjang` / `Add to Cart`
  - Opening `https://www.tokopedia.com/cart`
  - Clicking `Beli` / `Checkout` from `/cart` **only** to open the `/cart/shipment` checkout summary and inspect delivery cost and final total
- **FORBIDDEN (NEVER click or press Enter/Space, even for COD / `Bayar di Tempat`)**:
  - `Bayar` / `Bayar Sekarang`
  - `Buat Pesanan`
  - `Konfirmasi Pembayaran` / `Proses Pembayaran`
  - `Lanjut ke Pembayaran` (final payment submit)
  - `Beli Langsung` (instant buy shortcut)
  - `Beli Lagi` / `Buy Again`
  - `Pay Now` / `Place Order`
- Stop at the checkout summary ("only ordering or paying is left"), keep the tab with `mimic tab keep`, and hand over to the human. If Mimic's payment guard blocks a button, never bypass it.

## Captcha, Blocks & Login

- **Passwords & SMS/OTP codes**: Only the human enters them. If login expired, stop and run `mimic human`.
- **Captcha or traffic block**: Try `mimic captcha` once only for a simple checkbox; on puzzles, QR codes, or rate blocks, stop immediately, do not retry quickly, and hand over with `mimic human` (or `mimic human --open` from terminal agents).
