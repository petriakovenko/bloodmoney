# Releasing BloodMoney

Releases are built and published from a Mac with one script. It needs Blood, Xcode
Command Line Tools and a signed-in [GitHub CLI](https://cli.github.com).

1. Raise `VERSION` in `packages/core/lib.blood` and write
   `docs/releases/<version>.md`. That file becomes the release text.
2. Commit both and `git push origin dev`.
3. `sh scripts/release.sh --dry-run` runs every step except publishing.
4. `sh scripts/release.sh`

The script checks, lints and tests the commit, builds the app, tries the packed
copy, and creates the GitHub release and its tag `v<version>` with
`BloodMoney.dmg`, `BloodMoney.zip` and `SHA256SUMS.txt`. It pushes no commits. It
refuses uncommitted changes, a commit that isn't the newest on GitHub's `dev`, and
a version that is already released.

The newest release is GitHub's "Latest", so
`https://github.com/petriakovenko/bloodmoney/releases/latest/download/BloodMoney.dmg`
never changes.

## Signing

The app has an ad hoc signature, because there is no Apple Developer ID yet. macOS
blocks the first launch of a copy downloaded with a browser until the user chooses
**Open Anyway** in **System Settings → Privacy & Security**. A copy installed by
`scripts/install.sh` opens right away, because `curl` doesn't mark its downloads
for that check. Notarizing needs the Apple Developer Program.

## Updates

Updates are manual: the app never uses the network, so it can't look for a new
version. Running `scripts/install.sh` again installs the newest one.
