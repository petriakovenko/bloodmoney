#!/bin/sh
# Packs dist/BloodMoney.app into the files a release carries:
# dist/release/BloodMoney.dmg, BloodMoney.zip and SHA256SUMS.txt.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP="dist/BloodMoney.app"
OUT="dist/release"
if [ ! -d "$APP" ]; then
  echo "error: $APP is missing. Run scripts/bundle-macos.sh first." >&2
  exit 1
fi
codesign --verify --deep --strict "$APP"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
rm -rf "$OUT"
mkdir -p "$OUT"

ditto -c -k --sequesterRsrc --keepParent "$APP" "$OUT/BloodMoney.zip"

mkdir "$WORK/dmg"
ditto "$APP" "$WORK/dmg/BloodMoney.app"
ln -s /Applications "$WORK/dmg/Applications"
hdiutil create -quiet -fs APFS -format ULFO -volname BloodMoney -srcfolder "$WORK/dmg" "$OUT/BloodMoney.dmg"

(cd "$OUT" && shasum -a 256 BloodMoney.dmg BloodMoney.zip > SHA256SUMS.txt)
echo "Packed:"
ls -lh "$OUT" | tail -n +2
