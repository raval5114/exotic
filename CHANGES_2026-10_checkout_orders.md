# App update — Checkout, Payment, Orders & UX pass (Oct 2026)

## New (lib/core, lib/features)
- `core/api/api_client.dart` — JSON client for `/api/v1`, token storage (`SessionStore`), friendly errors.
- `core/env.dart` — backend URL (`--dart-define=XOTIC_LEGACY_API=...` for staging/local).
- `core/ui/xui.dart` — small UI kit (sections, price details, sticky price bar, steps, empty/error states, skeletons, toasts) using the existing theme colours.
- `features/checkout/*` — Order Summary → Payment → Result:
  - server-priced summary (stock, COD availability, iThink delivery charge per item, delivery date)
  - address picker sheet (add / edit / select), Buy-now quantity stepper
  - Pay Online via **Cashfree SDK** (UPI, cards, net-banking, wallets, EMI) or **Cash on Delivery**
  - payment always re-verified on the server, retry payment / switch to COD on failure,
    price-change detection, double-tap protection (idempotency key)
- `features/orders/*` — My Orders (search, filters, pagination, pull-to-refresh) and
  Order Details (tracking timeline, courier/AWB, track link, cancel with reason,
  return/replacement request, address, payment & price breakdown).

## Routes
`/checkout` (extra: `CheckoutRequest`), `/order-result`, `/orderList`, `/order/:orderNo`,
`/home/orders`, `/home/orders/:orderNo`. Old `/payment` route and the mock order/payment
screens were removed.

## Fixes
- Login: token-based session (no password stored on the device); OTP is generated and verified
  on the server (SMTP password removed from the app); forgot-password now really resets the password.
- All customer API calls send the login token (server no longer trusts `c_id`).
- Cart: totals were wrong after quantity changes; flat discounts showed as "300% OFF";
  fake seller name / "₹40 delivery" removed; Save for later (→ wishlist), Buy this now,
  remove confirmation, product tap, prices in ₹1,23,456 format.
- Home: delivery address never showed (addresses loaded before the header listened).
- Default address now also saved on the server.
- Mock ads, fake coupons, fake bank offers, fake size chart, fake seller rating and
  placeholder "Deliver to: Delivery Name 000000" removed from production screens.
- Profile: every menu item works (dead options removed; help/policies open the website).
- Avatar shows initials when there is no photo; brand name "Xotic" everywhere.
- Category screen: auto-selects first category, proper empty/error state.
- Wishlist: no raw exception text shown to users.
- Android: removed SMS permissions (Play Store policy), added UPI intent queries.
- Fixed Linux/CI build break (`controllers/Products/` vs `products/` import case).

## Build notes
- `flutter pub get` (adds `flutter_cashfree_pg_sdk`, removes `mailer`).
- Deploy the PHP API (`xotic/api/v1`) **before** shipping this build.
- Cashfree environment (SANDBOX/PRODUCTION) is decided by the server config.
