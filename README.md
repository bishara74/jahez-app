# Sumac: order ahead, earn rewards

A full-stack portfolio project: a customer app for a (fictional) Palestinian food group with three brands — **Taboon House** (home-style meals), **Thalj Creamery** (ice cream and sweets) and **Zaytoun Café**. Customers browse menus, order ahead for pickup, watch their order move through the kitchen live, and earn and spend loyalty points. The whole app works in **English and Arabic (right-to-left)**.

- **Frontend:** Flutter (Dart) — runs in Chrome, as a Windows desktop app, or on a phone
- **Backend:** Java 17+ / Spring Boot 3 REST API — menu, orders, live order status, loyalty points

> Inspired by the kind of group-wide loyalty app a company like Jala Group could offer its brands. All names, brands and data here are made up; no third-party logos or images are used (food is shown as emoji).

| Menu | Item | Cart with points | Live status | Points earned | Rewards | Arabic (RTL) |
|---|---|---|---|---|---|---|
| ![](docs/screenshots/01_menu.png) | ![](docs/screenshots/03_item.png) | ![](docs/screenshots/07_cart_points.png) | ![](docs/screenshots/10_track_ready.png) | ![](docs/screenshots/11_celebrate.png) | ![](docs/screenshots/13_rewards.png) | ![](docs/screenshots/16_ar_menu.png) |

![Desktop layout](docs/screenshots/18_desktop_menu.png)

## What's interesting in it

- **Tatreez design system.** The visual identity comes from Palestinian cross-stitch embroidery: tier progress and the order timeline are drawn as rows of cross-stitches that get "sewn" as progress grows, and the loyalty card has an embroidered border, all painted with `CustomPainter` (`app/lib/ui/core/tatreez.dart`). Palette: olive ink, sumac red, limestone, saffron.
- **Motion that answers the user:** Hero transition from menu card to item page, items fly along an arc into the bag and the badge pops, the "View order" bar slides in, totals tween, a pulsing marker on the live order timeline, and a points count-up when you collect your order. All motion turns off when the OS asks for reduced motion.
- **Live order status:** the backend simulates the kitchen (Placed → Preparing → Ready, one step every 8 s); the app polls while the order is active. Points are credited when the customer confirms pickup.
- **Loyalty rules on the server:** 10 points per ₪1, 100 points = ₪1 off at checkout, tiers by lifetime points (Green 0, Silver 2,000, Gold 5,000), reward redemption, refunds on cancel.
- **Bilingual + RTL** with Flutter's `gen-l10n` (`app/lib/l10n/*.arb`); one tap switches the whole layout to right-to-left.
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

(In VS Code with the Java extension pack you can also open `SumacApplication.java` and click **Run**.)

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

Try it: add a few items, open the bag, slide **Use points**, place the order, and watch it move to *Ready for pickup* (about 16 s). Tap **I've picked it up** to collect points. Switch to Arabic with the **العربية** button.

## API

| Method | Path | Description |
|---|---|---|
| GET | `/api/brands` | Brands with colours and taglines (EN/AR) |
| GET | `/api/menu?brandId=` | Menu items, optionally filtered by brand |
| GET | `/api/menu/{id}` | One menu item |
| GET | `/api/branches` | Pickup branches |
| POST | `/api/orders` | Place an order `{customerId, branchId, items:[{menuItemId, quantity}], redeemPoints}` |
| GET | `/api/orders?customerId=` | A customer's orders, newest first |
| GET | `/api/orders/{id}` | One order with status history |
| POST | `/api/orders/{id}/pickup` | Confirm pickup (credits points; order must be READY) |
| POST | `/api/orders/{id}/cancel` | Cancel (only while PLACED; refunds points) |
| GET | `/api/rewards` | Reward catalogue |
| GET | `/api/loyalty/{customerId}` | Balance, tier, progress and history |
| POST | `/api/loyalty/{customerId}/redeem` | Redeem a reward `{rewardId}` |

Data is in memory and resets when the server restarts. The demo customer is `demo` ("Layla").

## Deploying (for a live link)

- **Backend → Render (free):** push the repo to GitHub, then in Render choose *New → Blueprint* and pick the repo; `render.yaml` builds `backend/Dockerfile`. Free instances sleep when idle and take ~1 minute to wake; the app's demo mode covers that.
- **Web app → Vercel:** import the repo in Vercel, set **Root Directory** to `app`, and add an environment variable `API_BASE_URL` = your Render URL (e.g. `https://sumac-api.onrender.com`). `app/vercel.json` installs Flutter and runs the build. Without `API_BASE_URL` the site runs fully in demo mode.
- Alternative: build locally with `flutter build web --release --no-web-resources-cdn --dart-define=API_BASE_URL=...` and deploy the `app/build/web` folder with `vercel deploy build/web`.

## Assumptions in this first version

- One demo customer, no sign-in; payments are out of scope (pay at pickup).
- In-memory storage on the server (no database yet). A next step would be PostgreSQL with Spring Data JPA.
- Order progress is simulated by a timer instead of a kitchen screen.
- Prices in shekels (₪); the Arabic copy uses a light Palestinian dialect for friendly lines and standard Arabic elsewhere.
