#!/usr/bin/env bash
# publish.sh <folder>: creates the GitHub release v$VERSION, and its tag, on the
# commit this run built, with the files in <folder>. A stable release becomes
# "Latest", so releases/latest/download/BloodMoney.dmg always is the newest one.
#
# Environment: CHANNEL, VERSION, GH_TOKEN and GitHub's own GITHUB_* variables.
set -euo pipefail

folder=$1
(cd "$folder" && sha256sum --check --strict SHA256SUMS.txt)

case "$CHANNEL" in
  stable)
    title="BloodMoney $VERSION"
    notes="docs/releases/$VERSION.md"
    flags=(--latest)
    ;;
  dev)
    title="BloodMoney dev ${VERSION#0.0.0-dev-}"
    notes=$(mktemp)
    echo "A build of $GITHUB_SHA from \`dev\`, for testing." > "$notes"
    flags=(--prerelease --latest=false)
    ;;
  *)
    echo "::error::The $CHANNEL channel publishes nothing."
    exit 1
    ;;
esac

gh release create "v$VERSION" --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" \
  --title "$title" --notes-file "$notes" "${flags[@]}" \
  "$folder/BloodMoney.dmg" "$folder/BloodMoney.zip" "$folder/SHA256SUMS.txt" | tee -a "$GITHUB_STEP_SUMMARY"
