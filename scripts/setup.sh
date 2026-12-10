#!/usr/bin/env bash
set -euo pipefail
printf 'Проверка среды (без установки)\n'
for tool in clang make git perl python3; do command -v "$tool" || true; done
if [[ -z "${THEOS:-}" || ! -f "$THEOS/makefiles/common.mk" ]]; then
  echo 'Theos не настроен. Официальная инструкция: https://theos.dev/docs/installation-linux'
  exit 2
fi
find "$THEOS/sdks" -maxdepth 1 -name 'iPhoneOS*.sdk' -print
printf 'arm64e для SpringBoard требует отдельной проверки ABI: https://theos.dev/docs/rootless\n'
