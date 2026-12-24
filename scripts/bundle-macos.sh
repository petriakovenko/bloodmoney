#!/bin/sh
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

export PATH="$HOME/.blood/bin:$PATH"
mkdir -p dist

# Ensure AppIcon.icns is built from assets/icon-1024.png if missing or stale
if [ ! -f assets/AppIcon.icns ] || [ assets/icon-1024.png -nt assets/AppIcon.icns ]; then
  if [ ! -f assets/icon-1024.png ]; then
    echo "error: assets/icon-1024.png is missing" >&2
    exit 1
  fi
  echo "Building assets/AppIcon.icns from assets/icon-1024.png..."
  ICONSET="assets/AppIcon.iconset"
  rm -rf "$ICONSET"
  mkdir -p "$ICONSET"
  for sz in 16 32 128 256 512; do
    sips -z "$sz" "$sz" assets/icon-1024.png --out "$ICONSET/icon_${sz}x${sz}.png" >/dev/null
    sz2=$((sz * 2))
    sips -z "$sz2" "$sz2" assets/icon-1024.png --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o assets/AppIcon.icns
  rm -rf "$ICONSET"
fi

echo "Building bloodmoney CLI..."
blood build bm.cli.main -o dist/bloodmoney

echo "Building BloodMoney desktop app..."
blood build bm.desktop.main -o dist/BloodMoneyApp

APP="dist/BloodMoney.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp dist/BloodMoneyApp "$APP/Contents/MacOS/BloodMoneyApp"
cp dist/bloodmoney "$APP/Contents/MacOS/bloodmoney"
cp assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp skills/bloodmoney/SKILL.md "$APP/Contents/Resources/SKILL.md"
chmod +x "$APP/Contents/MacOS/BloodMoneyApp" "$APP/Contents/MacOS/bloodmoney"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>BloodMoneyApp</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>org.bloodmoney.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>BloodMoney</string>
    <key>CFBundleDisplayName</key>
    <string>BloodMoney</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

touch "$APP"
echo "Built:"
echo "  CLI: dist/bloodmoney"
echo "  App: dist/BloodMoney.app (with AppIcon.icns + bundled SKILL.md)"