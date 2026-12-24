#!/bin/sh
# Releases the current commit from this Mac: tests it, builds the app, and
# creates the GitHub release v<VERSION>, with its tag, from the packed files.
#
#   sh scripts/release.sh --dry-run    everything except publishing
#   sh scripts/release.sh
set -eu

REPO="petriakovenko/bloodmoney"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
export PATH="$HOME/.blood/bin:$PATH"

die() {
  echo "error: $1" >&2
  exit 1
}

DRY=""
case "${1:-}" in
  "") ;;
  --dry-run) DRY=1 ;;
  *) die "Unknown option $1. The only one is --dry-run." ;;
esac

VERSION="$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' packages/core/lib.blood)"
NOTES="docs/releases/$VERSION.md"
SHA="$(git rev-parse HEAD)"

if [ -z "$DRY" ]; then
  [ -f "$NOTES" ] || die "Write the release notes in $NOTES first."
  [ -z "$(git status --porcelain)" ] || die "Commit or stash your changes first."
  [ "$(git ls-remote origin refs/heads/dev | cut -f1)" = "$SHA" ] || die "This commit isn't the newest one on GitHub's dev. Push it first."
  [ -z "$(git ls-remote origin "refs/tags/v$VERSION")" ] || die "v$VERSION is already released. Raise VERSION in packages/core/lib.blood."
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

blood pkg fetch
blood check
blood lint > "$WORK/lint.txt" 2>&1 || { cat "$WORK/lint.txt" >&2; die "blood lint failed."; }
if grep ' warning' "$WORK/lint.txt" >&2; then die "blood lint has warnings."; fi
blood test

sh scripts/bundle-macos.sh
sh scripts/package-macos.sh

# Try the files people will download, not the ones they were made from.
ditto -x -k dist/release/BloodMoney.zip "$WORK"
APP="$WORK/BloodMoney.app"
codesign --verify --deep --strict "$APP"
[ "$("$APP/Contents/MacOS/bloodmoney" --version)" = "bloodmoney $VERSION" ] || die "The packed app isn't version $VERSION."
BLOODMONEY_CLI="$APP/Contents/MacOS/bloodmoney" sh scripts/seed-demo.sh "$WORK/demo.sqlite" >/dev/null

if [ -n "$DRY" ]; then
  echo "BloodMoney $VERSION is ready in dist/release. Nothing was published."
  exit 0
fi

gh release create "v$VERSION" --repo "$REPO" --target "$SHA" --latest \
  --title "BloodMoney $VERSION" --notes-file "$NOTES" \
  dist/release/BloodMoney.dmg dist/release/BloodMoney.zip dist/release/SHA256SUMS.txt
