#!/bin/sh
# Installs BloodMoney from its GitHub releases into /Applications, or updates it:
#
#   sh install.sh            the newest stable release
#   sh install.sh VERSION    that one, for example 0.1.0 or 0.0.0-dev-12
#
# BLOODMONEY_INSTALL_DIR installs somewhere other than /Applications.
# Your ledger is not touched.
set -eu

REPO="petriakovenko/bloodmoney"
DIR="${BLOODMONEY_INSTALL_DIR:-/Applications}"
APP="$DIR/BloodMoney.app"

die() {
  echo "error: $1" >&2
  exit 1
}

# Everything is in one function, so a download cut short runs nothing.
main() {
  [ "$(uname -sm)" = "Darwin arm64" ] || die "BloodMoney needs a Mac with Apple silicon."
  [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 15 ] || die "BloodMoney needs macOS 15 or later."
  if pgrep -xq BloodMoneyApp; then die "BloodMoney is open. Quit it, then run this again."; fi

  if [ $# -gt 0 ]; then
    url="https://github.com/$REPO/releases/download/v${1#v}"
  else
    url="https://github.com/$REPO/releases/latest/download"
  fi

  work="$(mktemp -d)"
  trap 'rm -rf "$work"' EXIT
  for file in BloodMoney.zip SHA256SUMS.txt; do
    curl -fsSL --proto '=https' --retry 3 -o "$work/$file" "$url/$file" || die "Could not download $url/$file"
  done
  (cd "$work" && grep ' BloodMoney.zip$' SHA256SUMS.txt | shasum -a 256 -c - >/dev/null) ||
    die "The download does not match its checksum."

  ditto -x -k "$work/BloodMoney.zip" "$work/new"
  codesign --verify --deep --strict "$work/new/BloodMoney.app" || die "The app's signature is broken."

  mkdir -p "$DIR"
  [ -w "$DIR" ] || die "$DIR is not writable. Set BLOODMONEY_INSTALL_DIR to another folder."
  # Copy next to the old app first, so a full disk leaves the old one in place.
  rm -rf "$APP.new"
  ditto "$work/new/BloodMoney.app" "$APP.new"
  rm -rf "$APP"
  mv "$APP.new" "$APP"
  echo "Installed $("$APP/Contents/MacOS/bloodmoney" --version) at $APP"
}

main "$@"
