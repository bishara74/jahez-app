<img src="docs/jahez-logo.png" alt="Jahez" height="72">

# Jahez (جاهز): order ahead, delivery and rewards

A full-stack portfolio project: a customer app for a (fictional) Palestinian food group with three brands — **Taboon House** (home-style meals), **Thalj Creamery** (ice cream and sweets) and **Zaytoun Café**. Customers browse menus, order for **pickup or delivery**, watch the kitchen work on their order, follow the **driver live on a map**, and earn and spend loyalty points. The whole app works in **English and Arabic (right-to-left)**.

**Live demo:** [jahez-app.vercel.app](https://jahez-app.vercel.app) · API: [jahez-api.onrender.com/api/health](https://jahez-api.onrender.com/api/health) (free tier, so the first request after a quiet spell can take up to a minute while the server wakes)

- **Frontend:** Flutter (Dart) — runs in Chrome, as a Windows desktop app, or on a phone
- **Backend:** Java 17+ / Spring Boot 3 REST API — menu, orders, order status, delivery tracking, loyalty points

> A demo project. "Jahez" (Arabic for "ready") is used here as a demo name only; this project is not affiliated with the Jahez delivery app or any company, and its logo and design are original. Inspired by the kind of group-wide app a company like Jala Group could offer its brands. All brands, people and data are made up. Food photos are from Unsplash ([credits](docs/CREDITS.md)).

| Menu | Item | Cart with points | Live status | Points earned | Rewards | Arabic (RTL) |
|---|---|---|---|---|---|---|
| ![](docs/screenshots/01_menu.png) | ![](docs/screenshots/03_item.png) | ![](docs/screenshots/07_cart_points.png) | ![](docs/screenshots/10_track_ready.png) | ![](docs/screenshots/11_celebrate.png) | ![](docs/screenshots/13_rewards.png) | ![](docs/screenshots/16_ar_menu.png) |

| Pickup or delivery | Driver on the way | Delivered | Arabic tracking |
|---|---|---|---|
| ![](docs/screenshots/20_cart_delivery.png) | ![](docs/screenshots/21_on_the_way.png) | ![](docs/screenshots/22_delivered.png) | ![](docs/screenshots/24_ar_delivery.png) |

![Desktop delivery tracking](docs/screenshots/23_desktop_delivery.png)

![Desktop menu](docs/screenshots/18_desktop_menu.png)

(Screenshots were taken in a sandbox that blocks the map tile server, so the map shows a plain grid; on a normal connection it shows CARTO street tiles.)

## What's interesting in it

- **Tatreez design system.** The visual identity comes from Palestinian cross-stitch embroidery: tier progress and the order timeline are drawn as rows of cross-stitches that get "sewn" as progress grows, and the loyalty card has an embroidered border, all painted with `CustomPainter` (`app/lib/ui/core/tatreez.dart`). Palette: olive ink, pomegranate red, limestone, saffron.
- **Motion that answers the user:** Hero transition from menu card to item page, items fly along an arc into the bag and the badge pops, the "View order" bar slides in, totals tween, a pulsing marker on the live order timeline, and a points count-up when you collect your order. All motion turns off when the OS asks for reduced motion.
- **Live order status over WebSockets:** every order change is pushed to the customer, the kitchen board and drivers through one socket per app (`/ws`, `backend/.../live/LiveHub.java`). The socket only carries small nudges ("order J-1048 is PREPARING"); the app then fetches through the normal API, so permissions stay in one place. It signs in with its first message instead of a token in the URL, reconnects with backoff, and slow polling remains as a fallback. When no staff member steps in, the backend runs the kitchen itself (Placed → Preparing → Ready, one step every 8 s). Points are credited when the customer confirms pickup.
- **Delivery with a live driver on real Beit Jala streets:** choose a saved address (Al-Madares Street, near Beit Jala Hospital, or Talitha Kumi) and the order is made at the nearest branch (haversine distance). Once it's cooked, a simulated driver (name, rating, vehicle, plate) drives from the Old Town branch along the real streets, traced once from OpenStreetMap with OSRM and bundled in `backend/src/main/resources/streets/beit-jala.json` (scripts in `tools/streets/`), so nothing calls a routing API at runtime. The driver card names the street they're on ("On Virgin Mary Street"), and the trip takes about 45 s. The app shows it on an OpenStreetMap map (`flutter_map`): the driven part of the route is solid, the rest dashed, the driver marker glides along the road between position updates and turns with the heading, and an "Arriving in m:ss" countdown runs until it lands. Points (food only, not the ₪8 fee) are credited on delivery.
- **Payments with a swappable provider** (`backend/.../payments/`): pay by card or cash at checkout. `CardProvider` has two implementations: a built-in test processor (like Stripe's test mode: 4242 4242 4242 4242 is approved, a card ending 0002 is declined, 9995 has no funds) and **Lahza**, a Palestinian gateway that settles in ILS, using its hosted checkout (`PAYMENTS_PROVIDER=lahza`, `LAHZA_SECRET_KEY`). The app's card form checks the number (Luhn, expiry) and keeps it on the device, sending only a token. A declined card places no order and gives back any points used. Cash is due until the customer collects the order or the driver hands it over, so the kitchen board shows "Cash ₪42" and the driver sees "Collect ₪42 in cash". Cancelled card orders are refunded, and every money movement is written to a `payments` table.
- **Promo codes, ratings, search and an inbox** (`backend/.../engage/`): codes are checked on the server against their rules (minimum order, first order only, uses per customer, delivery only), so `AHLAN15`, `BEITJALA5` and `FREEDELIVERY` each behave like a real offer; the cart re-checks the code whenever the bag changes. A customer can rate an order once they have it, and each dish shows its average on the menu. The menu search looks across all three brands, with Vegetarian, Under ₪15 and Top rated filters. Order updates and offers land in an in-app inbox (the bell), refreshed over the same socket.
- **Error tracking with Sentry:** the backend (`sentry-spring-boot-starter-jakarta`) and the Flutter app (`sentry_flutter`) report unexpected errors when `SENTRY_DSN` is set (Render for the API, Vercel for the web build). Expected answers such as a declined card or a wrong promo code are not reported, and no personal data is sent.
- **Loyalty rules on the server:** 10 points per ₪1, 100 points = ₪1 off at checkout, tiers by lifetime points (Green 0, Silver 2,000, Gold 5,000), reward redemption, refunds on cancel.
- **Bilingual + RTL** with Flutter's `gen-l10n` (`app/lib/l10n/*.arb`); one tap switches the whole layout to right-to-left.
- **AI features (OpenRouter):** the Spring Boot backend calls OpenRouter's OpenAI-compatible Chat Completions API (`backend/.../ai/AiClient.java`); the key never reaches the app.
  - *Ask Jahez* chat ordering: "something sweet under ₪20" or "غدا لـ2 أشخاص بحدود 70 شيكل". The model uses **tool calling** (`search_menu`, `add_to_bag`), so it can only suggest real items; every id is checked against the menu before the app shows an "Add to bag" button.
  - *Smart picks* on the menu: three items chosen from your past orders and the time of day, with a reason in English and Arabic (structured JSON answer).
  - *Live driver updates*: a one-line message per stage of the trip ("Rami is on Virgin Mary Street, almost at your door"), written in the background so tracking never waits on the AI.
  - Without `OPENROUTER_API_KEY` (or if the call fails or hits the per-minute cap) the same features answer from built-in bilingual menu rules, and the app says which one answered.
- **Postgres (Neon) for orders and points:** orders, their status history and the loyalty ledger are stored with plain SQL (`JdbcClient`, `backend/src/main/resources/schema.sql`). Set `DATABASE_URL` to a Neon connection string (pasted as is, `postgresql://...`); without it the API uses an in-memory H2 database, so it still runs with zero setup.
- **Demo mode:** if the API can't be reached (e.g. a free host is asleep), the app switches to an in-memory copy of the backend's rules and shows a small banner, so the live link never breaks.
- **Responsive:** bottom navigation on phones, a navigation rail and wider grids on desktop.
- **Architecture:** layered (UI / repository / services) following the Flutter team's architecture guidance; `provider` + `ChangeNotifier` view models.

## Project layout

```
backend/   Spring Boot API (Maven wrapper included, no install needed)
app/       Flutter app (web, Windows, Android, iOS targets)
docs/      Screenshots
render.yaml            Render blueprint for hosting the API
app/vercel.json        Vercel config for hosting the web app
.claude/skills/        Agent skills used while building (frontend-design, web-design-guidelines, deploy-to-vercel, Flutter team skills)
```

## Run it on Windows with VS Code (no Android Studio)

### 1. Install the tools (one time)

1. **Java 17 or newer** — e.g. [Eclipse Temurin 21](https://adoptium.net/). Check with `java -version`.
2. **Flutter SDK** (3.50 or newer, stable) — follow [Install Flutter on Windows](https://docs.flutter.dev/get-started/install/windows), choose *Web* as the target type. You only need the SDK zip + `PATH`; skip the Android Studio section.
3. **VS Code** with the **Flutter** extension (it installs the Dart extension too). Optional: **Extension Pack for Java** to run the backend from VS Code.
4. **Google Chrome** (for running the app on the web).
5. Optional, for the Windows desktop app: **Visual Studio 2022** (Community is fine) with the *Desktop development with C++* workload. Not needed for Chrome.

Run `flutter doctor`. It's fine if Android toolchain and Android Studio show ✗; you only need Chrome (and Visual Studio for Windows desktop).

### 2. Start the backend

In a terminal (PowerShell) in the project folder:

```powershell
cd backend
.\mvnw.cmd spring-boot:run
```

The API starts on http://localhost:8080. Check http://localhost:8080/api/health or http://localhost:8080/api/menu in a browser. Run the tests with `.\mvnw.cmd test`.

(In VS Code with the Java extension pack you can also open `JahezApplication.java` and click **Run**.)

### 3. Start the Flutter app

Open the `app` folder in VS Code (or a second terminal):

```powershell
cd app
flutter pub get
flutter run -d chrome
```

In VS Code: open `app`, pick **Chrome** (or **Windows**) in the device picker in the bottom-right status bar, then press **F5**.

Other options:

```powershell
flutter run -d windows                                   # Windows desktop app
flutter run -d chrome --dart-define=DEMO_MODE=true        # no backend needed
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:9090   # different API address
flutter test                                              # unit + widget tests
```

Try it: add a few items and open the bag. For **Pickup**, slide **Use points**, place the order, watch it move to *Ready for pickup* (about 16 s) and tap **I've picked it up** to collect points. For **Delivery**, pick an address, place the order, and after the kitchen steps the driver sets off on the map (about 45 s to arrive). Switch to Arabic with the **العربية** button.

### 4. Browser tests (optional)

`e2e/` clicks through the real web build against the real API with Playwright: ordering for pickup and delivery, card, cash, points, promo codes, ratings, accounts and password reset, the staff board, the driver app, Arabic, and starting with the server down. You need [Node.js](https://nodejs.org) 20 or newer. They use ports 8080 and 5000 and an in-memory database.

```powershell
cd backend
.\mvnw.cmd package -DskipTests
cd ..\app
flutter build web --no-web-resources-cdn --dart-define=API_BASE_URL=http://localhost:8080
cd ..\e2e
npm install
npx playwright install chromium
npm test
```

## API

Full interactive docs: **Swagger UI at `/swagger-ui.html`** (OpenAPI JSON at `/v3/api-docs`).

Requests for private data carry `Authorization: Bearer <access token>`. Menus, branches and rewards are public.

**Accounts**

| Method | Path | Description |
|---|---|---|
| GET | `/api/auth/config` | Sign-in options this server offers (Google client id, reset emails) |
| POST | `/api/auth/register` | `{name, email, password}` → tokens. New accounts get 500 welcome points |
| POST | `/api/auth/login` | `{email, password}` → tokens |
| POST | `/api/auth/google` | `{idToken}` from Google Identity Services → tokens (creates, reuses or links the account) |
| POST | `/api/auth/demo` | `{role: CUSTOMER\|STAFF\|DRIVER}` → a fresh demo account, no sign-up |
| POST | `/api/auth/refresh` | `{refreshToken}` → new access and refresh token (rotates) |
| POST | `/api/auth/logout` | `{refreshToken}` → signs out this device |
| POST | `/api/auth/logout-all` | Signs out every device |
| POST | `/api/auth/forgot` | `{email}` → emails a reset link (same answer whether the account exists or not) |
| POST | `/api/auth/reset` | `{token, password}` → sets the password, ends other sessions, signs in |
| GET / PATCH | `/api/me` | The signed-in user; PATCH `{name}` |
| POST | `/api/me/password` | `{currentPassword, newPassword}` |

**Ordering**

| Method | Path | Description |
|---|---|---|
| GET | `/api/brands` | Brands with colours and taglines (EN/AR) |
| GET | `/api/menu?brandId=` | Menu items, optionally filtered by brand |
| GET | `/api/menu/{id}` | One menu item |
| GET | `/api/branches` | Branches with map location |
| GET | `/api/addresses` | Saved Beit Jala delivery addresses |
| POST | `/api/orders` | Place an order `{branchId, fulfillment: PICKUP\|DELIVERY, addressId, items:[{menuItemId, quantity}], redeemPoints, payment:{method: CARD\|CASH, cardToken}}`. A declined card answers 402 |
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
| WS | `/ws` | Live updates. Send `{type:"auth", token}` first, then receive `order`, `board`, `jobs` and `location` nudges |

### How sign-in works

- **Passwords** are hashed with BCrypt (cost 12). Wrong emails take as long to check as wrong passwords, and the answer is the same, so accounts can't be discovered.
- **Access tokens** are JWTs signed with HS256 (`JWT_SECRET`), valid for 15 minutes, checked by Spring Security's resource server. They carry the user id, role and name.
- **Refresh tokens** are random 256-bit values, stored only as SHA-256 hashes, valid for 30 days and **rotated on every use**. Presenting an already-used refresh token is treated as theft and ends that whole session family.
- **Google sign-in**: the web app shows Google's button; the server verifies the ID token's signature against Google's keys, plus issuer, expiry and audience (`GOOGLE_CLIENT_ID`).
- **Limits**: sign-in, sign-up, demo and reset requests are rate limited per IP and per email (429 when exceeded).
- **Roles**: `CUSTOMER`, `DRIVER`, `STAFF`, `ADMIN`. Customers only ever see their own orders and points (another customer's order id answers 404).
- Schema changes are **Flyway** migrations in `backend/src/main/resources/db/migration`.

Order flow: pickup goes `PLACED → PREPARING → READY → PICKED_UP`; delivery goes `PLACED → PREPARING → OUT_FOR_DELIVERY → DELIVERED`. Delivery fee ₪8.

Orders, accounts and points are saved in Postgres when `DATABASE_URL` is set, otherwise in memory (reset on restart). Every "Try it as a guest" tap creates a separate demo account ("Layla") with some points history.

## Deploying (for a live link)

- **Database → Neon (free):** create a project at [neon.tech](https://neon.tech), copy the connection string, and paste it as `DATABASE_URL` when Render asks. Tables are created on first start.
- **AI → OpenRouter:** create a key at [openrouter.ai/keys](https://openrouter.ai/keys) and paste it as `OPENROUTER_API_KEY` in Render. `AI_MODEL` defaults to `anthropic/claude-haiku-5.5`; any OpenRouter model id works. `AI_MAX_CALLS_PER_MINUTE` (default 40) caps spend on the public demo.
- **Accounts:** Render generates `JWT_SECRET` and sets `APP_URL` (where reset links point) from `render.yaml`.
  - **Google sign-in:** in [Google Cloud Console → APIs & Services → Credentials](https://console.cloud.google.com/apis/credentials), configure the OAuth consent screen, then *Create credentials → OAuth client ID → Web application*. Add your site (e.g. `https://jahez-app.vercel.app`) and `http://localhost:5000` under **Authorized JavaScript origins**. Paste the client id as `GOOGLE_CLIENT_ID` in Render. The app reads it from the server, so Vercel needs nothing.
  - **Reset emails (optional):** create a key at [resend.com](https://resend.com) and set `RESEND_API_KEY` (and `MAIL_FROM` once you verify a domain). Without it, reset links are written to the server log.
- **Backend → Render (free):** push the repo to GitHub, then in Render choose *New → Blueprint* and pick the repo; `render.yaml` builds `backend/Dockerfile`. Free instances sleep when idle and take ~1 minute to wake; the app's demo mode covers that.
- **Web app → Vercel:** import the repo in Vercel, set **Root Directory** to `app`, and add an environment variable `API_BASE_URL` = your Render URL (e.g. `https://jahez-api.onrender.com`). `app/vercel.json` installs Flutter and runs the build. Without `API_BASE_URL` the site runs fully in demo mode.
- Alternative: build locally with `flutter build web --release --no-web-resources-cdn --dart-define=API_BASE_URL=...` and deploy the `app/build/web` folder with `vercel deploy build/web`.

## Assumptions

- Card payments use a built-in test processor unless Lahza keys are set; no real money moves in the demo.
- When no driver account takes a delivery, a simulated driver drives a route traced from real Beit Jala streets.
- Map tiles: © OpenStreetMap contributors, © CARTO (free basemap, fine for a demo; heavy production use needs a tile plan).
- When no staff member is signed in, a timer moves orders through the kitchen.
- Prices in shekels (₪); the Arabic copy uses a light Palestinian dialect for friendly lines and standard Arabic elsewhere.
