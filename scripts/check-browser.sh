#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/../.."
python3 -m http.server 8766 --bind 127.0.0.1 --directory LiquidCC/prototype > LiquidCC/work/http.log 2>&1 &
preview_pid=$!
trap 'kill "$preview_pid" 2>/dev/null || true' EXIT
for attempt in {1..30}; do
  if curl -sf http://127.0.0.1:8766/ > /dev/null; then break; fi
  sleep .1
done
LIQUIDCC_URL=http://127.0.0.1:8766 node LiquidCC/tests/browser.cjs
