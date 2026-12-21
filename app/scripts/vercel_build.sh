#!/usr/bin/env bash
# API_BASE_URL is set in the Vercel project's environment variables,
# e.g. https://sumac-api.onrender.com . Without it the app runs on demo data.
set -euo pipefail
FLUTTER="$HOME/flutter/bin/flutter"
"$FLUTTER" config --no-analytics
"$FLUTTER" pub get
if [ -n "${API_BASE_URL:-}" ]; then
  "$FLUTTER" build web --release --no-web-resources-cdn --dart-define=API_BASE_URL="$API_BASE_URL"
else
  "$FLUTTER" build web --release --no-web-resources-cdn --dart-define=DEMO_MODE=true
fi
