#!/usr/bin/env bash
# API_BASE_URL is set in the Vercel project's environment variables,
# e.g. https://jahez-api.onrender.com . Without it the app runs on demo data.
set -euo pipefail
FLUTTER="$HOME/flutter/bin/flutter"
"$FLUTTER" config --no-analytics
"$FLUTTER" pub get
# Optional: SENTRY_DSN (a Sentry Flutter project's DSN) turns on error reports.
SENTRY=(--dart-define=SENTRY_DSN="${SENTRY_DSN:-}")
if [ -n "${API_BASE_URL:-}" ]; then
  "$FLUTTER" build web --release --no-web-resources-cdn --dart-define=API_BASE_URL="$API_BASE_URL" "${SENTRY[@]}"
  sed -i "s|<!-- wake-api:.*-->|<script>fetch('${API_BASE_URL%/}/api/health', { mode: 'no-cors' }).catch(() => {});</script>|" build/web/index.html
else
  "$FLUTTER" build web --release --no-web-resources-cdn --dart-define=DEMO_MODE=true "${SENTRY[@]}"
fi
