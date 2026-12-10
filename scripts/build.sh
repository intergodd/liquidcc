#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
./scripts/setup.sh
# Только отдельное демоприложение. Нет install, SSH, respring или хуков.
make clean
make package FINALPACKAGE=1
