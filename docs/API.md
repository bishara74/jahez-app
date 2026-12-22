# API reference

[Back to the README](../README.md)

Full interactive docs: **Swagger UI at `/swagger-ui.html`** (OpenAPI JSON at `/v3/api-docs`).

Requests for private data carry `Authorization: Bearer <access token>`. Menus, branches and rewards are public.

## Accounts

| Method | Path | Description |
|---|---|---|
| GET | `/api/auth/config` | Sign-in options this server offers (Google client id, reset emails) |
| POST | `/api/auth/register` | `{name, email, password}` → tokens. New accounts get 500 welcome points |
| POST | `/api/auth/login` | `{email, password}` → tokens |
| POST | `/api/auth/google` | `{idToken}` from Google Identity Services → tokens (creates, reuses or links the account) |
| POST | `/api/auth/demo` | `{role: CUSTOMER\|STAFF\|DRIVER\|MANAGER}` → a fresh demo account, no sign-up |
| POST | `/api/auth/refresh` | `{refreshToken}` → new access and refresh token (rotates) |
| POST | `/api/auth/logout` | `{refreshToken}` → signs out this device |
| POST | `/api/auth/logout-all` | Signs out every device |
| POST | `/api/auth/forgot` | `{email}` → emails a reset link (same answer whether the account exists or not) |
| POST | `/api/auth/reset` | `{token, password}` → sets the password, ends other sessions, signs in |
| GET / PATCH | `/api/me` | The signed-in user; PATCH `{name}` |
| POST | `/api/me/password` | `{currentPassword, newPassword}` |

## Ordering

| Method | Path | Description |
|---|---|---|
| GET | `/api/brands` | Brands with colours and taglines (EN/AR) |
| GET | `/api/menu?brandId=` | Menu items, optionally filtered by brand |
| GET | `/api/menu/{id}` | One menu item |
| GET | `/api/branches` | Branches with map location |
| GET | `/api/addresses` | Saved Beit Jala delivery addresses |
| POST | `/api/orders` | Place an order `{branchId, fulfillment: PICKUP\|DELIVERY, addressId, items:[{menuItemId, quantity}], redeemPoints, payment:{method: CARD\|CASH, cardToken}, promoCode}`. A declined card answers 402 |
| POST | `/api/orders/{id}/payment` | After a hosted checkout: ask the provider whether the payment went through |
| GET | `/api/orders` | Your orders, newest first |
| GET | `/api/orders/{id}` | One order with status history (yours only; staff see all) |
| GET | `/api/orders/{id}/delivery` | Live delivery tracking: driver, route, current position, heading, progress, ETA |
| POST | `/api/orders/{id}/pickup` | Confirm pickup (credits points; pickup order must be READY) |
| POST | `/api/orders/{id}/cancel` | Cancel (only while PLACED; refunds points) |
| GET | `/api/ai` | Whether AI is on, and which model |
| POST | `/api/ai/chat` | Chat ordering `{locale, messages:[{role, text}]}` → `{text, items:[{menuItemId, quantity}], source}` |
| GET | `/api/ai/picks?hour=` | Three picks with reasons (`hour` is the customer's local hour) |
| GET | `/api/rewards` | Reward catalogue |
| GET | `/api/loyalty` | Your balance, tier, progress and history |
| POST | `/api/loyalty/redeem` | Redeem a reward `{rewardId}` |
| POST | `/api/orders/{id}/rating` | Rate an order you received `{stars: 1-5, comment}` |
| GET | `/api/ratings` | Average stars per dish |
| GET | `/api/promos` | Current offers |
| POST | `/api/promos/check` | Preview a code on the bag `{code, subtotal, redeemPoints, fulfillment}`. Checked again when the order is placed |
| GET | `/api/notifications` | Your inbox |
| POST | `/api/notifications/read` | Mark everything read |
| WS | `/ws` | Live updates. Send `{type:"auth", token}` first, then receive `order`, `board`, `jobs` and `location` nudges |

## Staff

Needs the `STAFF` or `ADMIN` role.

| Method | Path | Description |
|---|---|---|
| GET | `/api/staff/orders` | The board: open orders, plus the last six hours of finished ones |
| POST | `/api/staff/orders/{id}/accept` | Start preparing |
| POST | `/api/staff/orders/{id}/ready` | Food is ready |
| POST | `/api/staff/orders/{id}/reject` | Turn down a new order (refunds points and card payments) |
| PUT | `/api/staff/menu/{id}/availability` | `{soldOut}` |

## Drivers

Needs the `DRIVER` or `ADMIN` role.

| Method | Path | Description |
|---|---|---|
| GET | `/api/driver/jobs` | Deliveries waiting for a driver, and yours |
| POST | `/api/driver/jobs/{id}/accept` | Take a delivery |
| POST | `/api/driver/jobs/{id}/location` | Share your position `{lat, lng}` |
| POST | `/api/driver/jobs/{id}/delivered` | Confirm the drop-off |

## Managers

Needs the `MANAGER` or `ADMIN` role.

| Method | Path | Description |
|---|---|---|
| GET | `/api/manager/dashboard?days=7\|28\|84&branchId=` | Sales, top dishes and delivery times for one branch, or all of them when `branchId` is left out |

## Order flow

Pickup goes `PLACED → PREPARING → READY → PICKED_UP`; delivery goes `PLACED → PREPARING → READY → OUT_FOR_DELIVERY → DELIVERED`. Delivery fee ₪8.

Orders, accounts and points are saved in Postgres when `DATABASE_URL` is set, otherwise in memory (reset on restart). Every "Try it as a guest" tap creates a separate demo account ("Layla") with some points history.
