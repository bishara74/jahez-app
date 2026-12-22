# Run, test and deploy

[Back to the README](../README.md)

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

## Deploying (for a live link)

- **Database → Neon (free):** create a project at [neon.tech](https://neon.tech), copy the connection string, and paste it as `DATABASE_URL` when Render asks. Tables are created on first start.
- **AI → OpenRouter:** create a key at [openrouter.ai/keys](https://openrouter.ai/keys) and paste it as `OPENROUTER_API_KEY` in Render. `AI_MODEL` defaults to `anthropic/claude-haiku-5.5`; any OpenRouter model id works. `AI_MAX_CALLS_PER_MINUTE` (default 40) caps spend on the public demo.
- **Accounts:** Render generates `JWT_SECRET` and sets `APP_URL` (where reset links point) from `render.yaml`.
  - **Google sign-in:** in [Google Cloud Console → APIs & Services → Credentials](https://console.cloud.google.com/apis/credentials), configure the OAuth consent screen, then *Create credentials → OAuth client ID → Web application*. Add your site (e.g. `https://jahez-app.vercel.app`) and `http://localhost:5000` under **Authorized JavaScript origins**. Paste the client id as `GOOGLE_CLIENT_ID` in Render. The app reads it from the server, so Vercel needs nothing.
  - **Reset emails (optional):** create a key at [resend.com](https://resend.com) and set `RESEND_API_KEY` (and `MAIL_FROM` once you verify a domain). Without it, reset links are written to the server log.
- **Backend → Render (free):** push the repo to GitHub, then in Render choose *New → Blueprint* and pick the repo; `render.yaml` builds `backend/Dockerfile`. Free instances sleep when idle and take ~1 minute to wake; the app's demo mode covers that.
- **Web app → Vercel:** import the repo in Vercel, set **Root Directory** to `app`, and add an environment variable `API_BASE_URL` = your Render URL (e.g. `https://jahez-api.onrender.com`). `app/vercel.json` installs Flutter and runs the build. Without `API_BASE_URL` the site runs fully in demo mode.
- Alternative: build locally with `flutter build web --release --no-web-resources-cdn --dart-define=API_BASE_URL=...` and deploy the `app/build/web` folder with `vercel deploy build/web`.
