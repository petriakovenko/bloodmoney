#!/usr/bin/env bash
# plan.sh: decides the version of this run from its channel and branch, and
# refuses a stable release that isn't ready. Writes channel and version to
# $GITHUB_OUTPUT.
#
# Environment: CHANNEL, GH_TOKEN and GitHub's own GITHUB_* variables.
set -euo pipefail

die() {
  echo "::error::$1"
  exit 1
}

version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' packages/core/lib.blood)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "VERSION in packages/core/lib.blood must be X.Y.Z, not '$version'."

case "$CHANNEL" in
  stable)
    [ "$GITHUB_REF" = refs/heads/production ] || die "Stable releases run from production, not $GITHUB_REF_NAME."
    [ -f "docs/releases/$version.md" ] || die "Add release notes at docs/releases/$version.md first."
    if gh api "repos/$GITHUB_REPOSITORY/git/matching-refs/tags/v$version" --jq '.[].ref' | grep -qx "refs/tags/v$version"; then
      die "v$version is already released. Raise VERSION in packages/core/lib.blood first."
    fi
    ;;
  dev | check)
    [ "$GITHUB_REF" = refs/heads/dev ] || die "The $CHANNEL channel runs from dev, not $GITHUB_REF_NAME."
    version="0.0.0-dev-$GITHUB_RUN_NUMBER"
    ;;
  *) die "Unknown channel $CHANNEL." ;;
esac

{
  echo "channel=$CHANNEL"
  echo "version=$version"
} >> "$GITHUB_OUTPUT"
echo "Building $version ($CHANNEL) from $GITHUB_SHA." >> "$GITHUB_STEP_SUMMARY"
