---
name: shopee
description: Shop on Shopee Indonesia (shopee.co.id) using Mimic — search products via passive network capture, compare prices/ratings/sales/sellers, inspect the cart safely, add items on confirmation, and stop before placing orders or paying.
---

# Shopee Indonesia (`shopee.co.id`)

Search, compare, inspect the cart, and add items on `shopee.co.id` at a calm human pace without triggering traffic blocks or placing orders.

## Setup & Session Hygiene

- **Live profile required**: Fresh empty profiles trigger Shopee traffic blocks. Ensure the human's Shopee session is imported (`mimic login import shopee` on macOS) or signed in manually inside Mimic Browser.
- **Aligned fingerprint**: Keep timezone and languages consistent with Indonesia (e.g. `mimic identity set --timezone Asia/Makassar --languages id-ID,en-US`), verified via `mimic check`.
- **Tab isolation**: Always pass `--agent <id>` (or set `MIMIC_AGENT_ID`) and stay strictly in your own `mimic tab` window. Keep any checkout/cart tab awaiting human action open with `mimic tab keep`.

## Passive Network Capture ("Kitchen" Data)

Let the browser page issue its own requests while `mimic listen` records HTTP 2xx JSON payloads into `~/.mimic/captures/<agentId>/<timestamp>/`. **Never** send manual `fetch` or API calls from page JavaScript.

- **Search**:
  ```bash
  mimic listen "search/search_items" -- open "https://shopee.co.id/search?keyword=<url-encoded-query>"
  ```
  If already on Shopee search or home, keep submission inside the capture window (`mimic listen "search/search_items" -- fill @N "<query>" --enter`, or fill first and run `mimic listen "search/search_items" -- key Enter`), then scroll calmly (`mimic scroll down`).
- **Product details & reviews**:
  ```bash
  mimic listen "pdp/get_pc" "item/get_ratings" -- open "<product-url>"
  ```
  Scroll calmly (`mimic scroll down`); if reviews load lazily on scroll, capture them with `mimic listen "item/get_ratings" -- scroll down`.
- **Fallback**: If network capture yields no usable payload, read visible page text via `mimic text` and `mimic snap`, and **explicitly tell the human** that you used visible-page fallback data instead of structured network capture.

## Shopee API Parsing Rules

When reading captured `search/search_items`, `pdp/get_pc`, and `item/get_ratings` JSON files:

1. **Prices are scaled by `100_000` (`100000`)**: Divide raw API price integers by `100000` to get Indonesian Rupiah (IDR / Rp). Check `price`, `price_min`, `price_max`, and `price_before_discount`.
2. **Sponsored ads — use `adsid` ONLY**: A listing is sponsored **only** when `adsid` is truthy. **Never** use `item_card_displayed_asset.icon_in_image.ads_text` (`"Ad"`) — Shopee puts that field as a static template on every product.
3. **Inspect both search item shapes**:
   - Legacy `item_basic`: `name`, `price_min`, `price_max`, `price_before_discount`, `historical_sold`, `sold`, `item_rating.rating_star`, `item_rating.rating_count`, `stock`, `shop_name`, `is_official_shop` (`Shopee Mall`), `is_preferred_plus_seller` (`Star+`), `shop_location`.
   - Newer `item_data` + `item_card_displayed_asset`: `item_card_displayed_asset.name`, `item_data.item_card_display_price.price`, `item_data.item_card_display_sold_count.historical_sold_count`, `item_data.item_card_display_sold_count.monthly_sold_count`, `item_data.item_rating`, `item_data.shop_data.shop_name`, `item_card_displayed_asset.seller_flag.name`, `item_data.is_sold_out`.

## Shopping Workflow

1. **Clarify only missing essentials**: What to buy (English or Indonesian keywords work best), budget cap in IDR if needed, and priority (lowest price, `Shopee Mall`, fastest shipping, specific brand). Do not over-question clear requests.
2. **Search calmly**: Mimic enforces human pacing; never burst rapid navigations or reloads. Gather ~15–25 candidates; try Indonesian/English synonyms or brand terms if results are sparse.
3. **Filter & verify**: Discard items with zero sales and zero reviews, suspiciously low prices from unverified sellers, and irrelevant search noise. Read product descriptions and reviews (`pdp/get_pc` + `item/get_ratings` or `mimic text`) before recommending — never guess or invent prices or specs.
4. **Present top 3 candidates**:
   Show a clean comparison table (prices in IDR, sold count, rating, shop badge `Shopee Mall` / `Star+` / `Star`, shipping/location), followed by a **1-line recommendation** underneath:
   ```markdown
   | # | Product | Price (IDR) | Sold | Rating | Shop | Shipping / Notes |
   |---|---|---|---|---|---|---|
   | 1 | ... | Rp 249.000 | 1.2k | 4.9 | Shopee Mall | ... |
   ```
5. **Add to cart only after explicit confirmation**:
   Open the chosen product page (`mimic open "<product-url>"`), select required variations (color, size, model) with `mimic click`, set quantity (`mimic fill` or quantity `+`), click `Add To Cart` / `Masukkan Keranjang`, then run `mimic open "https://shopee.co.id/cart"` and verify the item actually appears. If a variant is unavailable, report `SOLD OUT` / `Stok Habis` honestly and suggest an alternative.

## Reading the Cart Safely

- Run `mimic open "https://shopee.co.id/cart"` and inspect items via `mimic snap` / `mimic text` (or `mimic read`), matching each cart entry by its product element, title, selected variation, quantity input value, and item total.
- **Never** rely on brittle text-line positions/indices, and **never** assume English-only labels. Shopee Indonesia switches between English and Indonesian (`Cart` / `Keranjang`, `Delete` / `Hapus`, `Quantity` / `Jumlah`, `Total`, `Variations` / `Variasi`, `Shopee Mall`, `Checkout`).
- **Never** remove, uncheck, or alter quantities of the human's existing cart items unless explicitly asked.

## Site-Specific Payment Guard (Level 3)

- **ALLOWED**:
  - `Add To Cart` / `Masukkan Keranjang`
  - Opening `https://shopee.co.id/cart`
  - Clicking `Checkout` on `/cart` solely to inspect delivery fees, discounts, and final total
  - Selecting delivery address, shipping method, voucher, or payment option (including inspecting `COD - Cek Dulu` / `COD (Bayar di Tempat)` totals) when asked
- **FORBIDDEN (NEVER click or trigger with Enter/Space, even for COD / `COD - Cek Dulu` / `Bayar di Tempat`)**:
  - `Place Order` / `Buat Pesanan`
  - `Buy Now` / `Beli Sekarang`
  - `Buy Again` / `Beli Lagi`
  - `Pay Now` / `Bayar Sekarang`
  - `Pay` / `Bayar`
  - `Confirm Order` / `Konfirmasi Pesanan`
- Stop at "only ordering or paying is left", run `mimic tab keep`, and tell the human which tab is ready. If Mimic's payment guard blocks a button (even by mistake), **never** bypass or unlock it — ask the human to click it.

## Traffic Blocks, Captcha, QR & Login

- **`/verify/traffic/error` or `Page Unavailable`**: **STOP immediately.** Do not hammer retries or reload repeatedly. Wait several minutes before at most one calm retry, or hand over via `mimic human`.
- **Simple "I'm not a robot" checkbox**: Run `mimic captcha` once calmly.
- **Complex captcha, QR code, or expired login**: **Never** enter passwords or SMS/OTP codes. Run `mimic human` (or `mimic human --open` if your terminal cannot display screenshots inline) and use `mimic screenshot` if needed so the human can complete it in Mimic Browser.
