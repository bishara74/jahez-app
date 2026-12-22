# Jahez on Android

GitHub builds the Android app, so nobody needs Android Studio. Every change merged to `main` that touches `app/` updates one release:

**[Download jahez.apk](https://github.com/bishara74/jahez-app/releases/download/android/jahez.apk)**

Open the file on an Android phone (Android 7 or newer) and allow installs from your browser when Android asks. The app talks to the same live API as the website.

## What the workflow does

`.github/workflows/android.yml` builds the APK, then installs it on an emulator and uses it (`e2e/android/smoke.py`): the released build has to start, and a copy pointed at a local API orders a delivery as a guest, follows the driver on the map, then signs in as a driver, takes a delivery and shares the phone's location. Pull requests get the APK and screenshots as downloads on the workflow run. Only `main` updates the release.

## Signing key (one time)

Android only updates an app when the new build has the same signature. Until a key is set, each build gets a temporary one, so people have to uninstall the old copy first. To fix that, make a key on your computer (`keytool` comes with Java) in PowerShell, **outside this folder**:

```powershell
cd $HOME\Documents
keytool -genkeypair -keystore jahez.keystore -storetype PKCS12 -alias jahez -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Jahez"
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\jahez.keystore")) | Set-Clipboard
```

Then in the repository's **Settings → Secrets and variables → Actions**, add two secrets:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | paste (the last command copied it) |
| `ANDROID_KEYSTORE_PASSWORD` | the password you chose |

Keep `jahez.keystore` and its password somewhere safe, and never commit them. Without them the installed app can't be updated.

Optional: a repository **variable** `SENTRY_DSN` turns on error reports from the Android app.

## Not on Android yet

- **Google sign-in.** Guest and email sign-in work. Google needs an Android OAuth client tied to the signing key above, so it comes after the key.
- **Location in the background.** A driver shares their location while the app is open.
