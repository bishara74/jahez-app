<img src="docs/jahez-logo.png" alt="Jahez" height="72">

# Jahez (جاهز)

[![CI](https://github.com/bishara74/jahez-app/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/bishara74/jahez-app/actions/workflows/ci.yml)

A food ordering platform for a made-up Palestinian restaurant group. Customers order for pickup or delivery and follow the driver on a map of Beit Jala, the kitchen runs a live order board, drivers take jobs from their phones, and managers see sales and delivery times. It works in English and in Arabic, right to left.

**Flutter · Java 17 · Spring Boot 3 · PostgreSQL · WebSockets**

### [Open the live demo](https://jahez-app.vercel.app)

![Placing a delivery order and following the driver](docs/demo/jahez-demo.gif)

[Watch the video in full quality](docs/demo/jahez-demo.mp4)

## Try it in two minutes

No sign-up needed. The first load can take up to a minute while the free API server wakes up.

1. Choose **Try it as a guest**, add a dish and place a delivery order. Pay with the test card the form offers. The kitchen and a driver run on their own, so you see the whole trip.
2. Open the site in a second window as **Branch staff**. Accept an order there and watch the customer's screen change.
3. Open a third window as **Driver** and take the delivery yourself.
4. Look around as **Manager** for sales, top dishes and delivery times. The history there is sample data, with real demo orders added on top.

Tap **العربية** (a translate icon on phones) at any point to switch the whole app to Arabic. There is also an [Android app](docs/android.md).

## Screenshots

| Menu | Live delivery tracking | Rewards | Arabic, right to left |
|---|---|---|---|
| ![Menu with loyalty points and picks for tonight](docs/screenshots/menu.png) | ![The driver on a street map with a countdown](docs/screenshots/tracking.png) | ![Points balance and rewards to redeem](docs/screenshots/rewards.png) | ![The menu in Arabic](docs/screenshots/arabic.png) |

**Kitchen board**

![Orders in columns from new to done](docs/screenshots/kitchen.png)

**Manager dashboard, with sample data**

![Sales chart, top dishes and delivery times](docs/screenshots/dashboard.png)

<details>
<summary><strong>The customer app on a desktop</strong></summary>

![The menu on a wide screen](docs/screenshots/desktop.png)

</details>

## Architecture

```mermaid
flowchart LR
    subgraph app["Flutter app: web, Windows, Android, iOS"]
        customer["Customer"]
        staff["Kitchen board"]
        driver["Driver"]
        manager["Manager dashboard"]
    end

    subgraph api["Spring Boot API"]
        security["Security<br/>JWT and roles"]
        orders["Orders, delivery, loyalty"]
        payments["Payments"]
        assistant["AI assistant"]
        live["Live updates"]
        reports["Sales reports"]
    end

    db[("PostgreSQL<br/>on Neon")]
    ai["OpenRouter"]
    lahza["Test processor<br/>or Lahza gateway"]

    app -->|"REST"| security
    security --> orders
    security --> assistant
    security --> reports
    orders --> payments
    orders --> live
    live -->|"WebSocket nudges"| app
    orders --> db
    reports --> db
    payments --> db
    payments --> lahza
    assistant --> ai
```

The web app is hosted on Vercel and the API on Render. [How it works in detail](docs/ARCHITECTURE.md), including an order's full path through the system.

## Engineering highlights

| | |
|---|---|
| **Live updates** | One WebSocket per app carries small nudges, and the app then reads through the normal API, so permission checks stay in one place. It reconnects with backoff and falls back to polling. |
| **Security** | Spring Security with 15-minute JWTs and refresh tokens that rotate on every use. Reusing an old refresh token ends the whole session. Google sign-in, rate limits and role checks are enforced on the server. |
| **Payments** | Card and cash behind one provider interface: a built-in test processor, and an adapter for Lahza, a Palestinian gateway. Cancelled card orders are refunded, and every charge is recorded. |
| **AI ordering** | "Lunch for 2 under ₪70" becomes a filled bag. The model works through menu search tools, and every item it suggests is checked against the real menu. Without AI, rules give the answer. |
| **Arabic first-class** | Full right-to-left layout, Arabic menu search, and Arabic copy written in a light Palestinian dialect. |
| **Design** | Progress bars and timelines are stitched like tatreez, Palestinian cross-stitch, drawn with Flutter's `CustomPainter`. |
| **Tests** | JUnit tests for the API, Flutter unit and widget tests, and Playwright tests that click through the real app as every role. All run in GitHub Actions on every pull request. |

## Run it locally

You need Java 17 or newer and the Flutter SDK. There is no database to install.

```bash
cd backend
./mvnw spring-boot:run        # Windows: .\mvnw.cmd spring-boot:run
```

```bash
cd app                        # in a second terminal
flutter pub get
flutter run -d chrome
```

The [setup guide](docs/SETUP.md) covers Windows step by step, the browser tests and deployment. The [API reference](docs/API.md) lists every endpoint, and the running API serves interactive docs at [`/swagger-ui.html`](https://jahez-api.onrender.com/swagger-ui.html).

## Project layout

| Folder | What's in it |
|---|---|
| [`app/`](app) | Flutter app |
| [`backend/`](backend) | Spring Boot API |
| [`e2e/`](e2e) | Playwright browser tests |
| [`docs/`](docs) | Architecture, API and setup guides |
| [`tools/streets/`](tools/streets) | Scripts that traced the delivery routes from OpenStreetMap |
| [`.claude/skills/`](.claude/skills) | Guides for the AI coding agent used while building |

## About this project

Jahez is a portfolio project by [Bishara](https://github.com/bishara74). "Jahez" is Arabic for "ready" and is used here only as a demo name. **This project is not affiliated with the Jahez delivery app or any other company**, and its logo and design are original. The brands, people and data are made up, and no real money moves.

Food photos are from Unsplash ([credits](docs/CREDITS.md)). Maps © OpenStreetMap contributors. In the pictures and video above, the background map was drawn from [Overture Maps](https://overturemaps.org) data, so it looks slightly different from the one in the app.
