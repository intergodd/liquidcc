#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
mkdir -p work
clang -std=c11 -Wall -Wextra -Werror tests/profile.c -o work/profile-test
./work/profile-test
node --check prototype/app.js
node --check prototype/glass.js
bash -n scripts/*.sh
python3 - <<'PY'
import plistlib
with open('Demo/Resources/Info.plist','rb') as f: plistlib.load(f)
print('PASS: plist, JavaScript and shell syntax')
PY
