# Releasing BloodMoney

One run of the **Release** workflow (`.github/workflows/release.yml`) checks,
tests, builds and publishes BloodMoney from one commit. Each published build is a
GitHub release with `BloodMoney.dmg`, `BloodMoney.zip` and `SHA256SUMS.txt`.

## Channels

| Channel | How | Version |
|---|---|---|
| dev | every push to `dev`, except docs | `0.0.0-dev-<run number>`, a prerelease |
| check | dispatch from `dev` | the same files, kept as a workflow artifact; publishes nothing |
| stable | dispatch from `production` | `VERSION` in `packages/core/lib.blood`; needs `docs/releases/<version>.md` |

The newest stable release is GitHub's "Latest", so
`https://github.com/petriakovenko/bloodmoney/releases/latest/download/BloodMoney.dmg`
never changes.

## A stable release

1. On `dev`, raise `VERSION` in `packages/core/lib.blood` and write
   `docs/releases/<version>.md`. That file becomes the release text.
2. `git push origin dev`, and wait for the dev build to pass.
3. `git push origin dev:production`
4. `gh workflow run release.yml --ref production -f channel=stable`

The workflow refuses a version that is already tagged. It creates the tag
`v<version>` together with the release, so a failed build leaves no tag.

## Who can write

The build job runs repository code with a read-only token. Only the publish job
can write to the repository, and it runs nothing from the build: it checks the
files against `SHA256SUMS.txt` and uploads them. Actions are pinned to a commit.

## Signing

The app has an ad hoc signature, because there is no Apple Developer ID yet. macOS
blocks the first launch of a copy downloaded with a browser until the user chooses
**Open Anyway** in **System Settings → Privacy & Security**. A copy installed by
`scripts/install.sh` opens right away, because `curl` doesn't mark its downloads
for that check.

Notarizing needs the Apple Developer Program. It belongs in a job of its own
between build and publish, so the certificate is never on a machine that runs
repository code.

## Building the files on a Mac

```sh
sh scripts/bundle-macos.sh       # dist/BloodMoney.app
sh scripts/package-macos.sh      # dist/release/
```

Updates are manual: the app never uses the network, so it can't look for a new
version. Running `scripts/install.sh` again installs the newest one.
