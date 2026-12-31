#!/bin/sh
# Builds the web app, with offline support, into build/web.
# The first argument is the folder it's served from (GitHub Pages by default).
set -eu
cd "$(dirname "$0")/.."

flutter build web --release \
  --base-href "${1:-/witch_hunt_flutter/}" \
  --no-web-resources-cdn \
  --web-content-hash \
  --no-wasm-dry-run

dart run tool/make_service_worker.dart
