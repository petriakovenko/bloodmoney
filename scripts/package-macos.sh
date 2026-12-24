#!/bin/sh
# Packs dist/BloodMoney.app into the files a release carries:
# dist/release/BloodMoney.zip and SHA256SUMS.txt, which scripts/install.sh reads.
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

rm -rf "$OUT"
mkdir -p "$OUT"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$OUT/BloodMoney.zip"
(cd "$OUT" && shasum -a 256 BloodMoney.zip > SHA256SUMS.txt)
echo "Packed:"
ls -lh "$OUT" | tail -n +2
