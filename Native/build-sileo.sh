#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
base=$PWD
rev=3656bb1d3f09d3e1ed7ea5132ddf04a270934ea8
mkdir -p work
src=$(mktemp -d "$base/work/source.XXXXXX")
if [[ -n "${LIQUIDASS_SOURCE:-}" ]]; then
  git -C "$LIQUIDASS_SOURCE" archive "$rev" | tar -xf - -C "$src"
else
  git clone --no-checkout https://github.com/winaviation-tweaks/liquidass.git "$src"
  git -C "$src" checkout --detach "$rev"
fi
cd "$src"
git apply --check "$base/LiquidCC.patch"
git apply "$base/LiquidCC.patch"
python3 - <<'PY'
from pathlib import Path
p=Path('control')
fields={'Name':'LiquidCC / LiquidAss (experimental iOS 18.0)','Version':'0.1.1-2b+liquidcc1','Description':'Experimental LiquidAss material selection for Control Center. Unverified on iOS 18.0. Includes the original LiquidAss components.'}
lines=[]
for line in p.read_text().splitlines():
 k=line.partition(':')[0]
 if k in fields: line=k+': '+fields[k]
 if k=='Depends':
  line=line.replace('firmware (>= 14.0), firmware (<< 26.0)','firmware (>= 18.0), firmware (<< 18.1)')
  assert 'firmware (<< 18.1)' in line
 lines.append(line)
p.write_text('\n'.join(lines)+'\n')
PY
echo "Prepared experimental sources in $src"
if [[ "${1:-}" == --prepare-only ]]; then exit 0; fi
missing=0
for tool in xcrun ldid dpkg-deb; do
  command -v "$tool" >/dev/null || { echo "Missing $tool"; missing=1; }
done
[[ -f "${THEOS:-}/makefiles/common.mk" ]] || { echo 'Missing Theos'; missing=1; }
[[ -d "${THEOS:-}/sdks/iPhoneOS16.5.sdk" ]] || { echo 'Missing upstream build SDK 16.5'; missing=1; }
if ((missing)); then exit 2; fi
builder=make
if command -v gmake >/dev/null; then builder=gmake; fi
"$builder" package THEOS_PACKAGE_SCHEME=rootless ARCHS="arm64 arm64e" FINALPACKAGE=1
shopt -s nullglob
files=(packages/*.deb)
[[ ${#files[@]} == 1 ]] || { echo 'Expected one new package'; exit 3; }
deb=${files[0]}
[[ $(dpkg-deb -f "$deb" Architecture) == iphoneos-arm64 ]]
[[ $(dpkg-deb -f "$deb" Package) == dylv.liquidass ]]
dpkg-deb -f "$deb" Depends | grep -F 'firmware (<< 18.1)'
dpkg-deb -x "$deb" inspected
lib=inspected/var/jb/Library/MobileSubstrate/DynamicLibraries
for name in liquidass LiquidAssBackboardd; do
  test -s "$lib/$name.dylib"
  xcrun lipo "$lib/$name.dylib" -verify_arch arm64e
done
test -d inspected/var/jb/Library/PreferenceBundles/LiquidAssPrefs.bundle
mkdir -p "$base/packages"
cp "$deb" "$base/packages/"
echo "Package structure checked. Device compatibility untested: $base/$deb"
