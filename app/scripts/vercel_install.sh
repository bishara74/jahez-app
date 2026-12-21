#!/usr/bin/env bash
# Vercel's build image has no Flutter, so fetch the stable SDK into the build cache.
set -euo pipefail
if [ ! -d "$HOME/flutter" ]; then
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$HOME/flutter"
fi
"$HOME/flutter/bin/flutter" --version
