# BloodMoney Agent Guide

Local-first personal accounting for macOS, written in [Blood](https://github.com/anomalyco/blood) `0.0.22`: a native app, the `bloodmoney` command and an Agent Skill over one SQLite ledger. `README.md` and `docs/` describe current behavior; this file is the engineering contract. Documentation index: [`docs/README.md`](docs/README.md).

## Workflow

```sh
export PATH="$HOME/.blood/bin:$PATH"
blood test                       # inner loop
blood check && blood lint        # finish gate; lint must report no warnings in packages/
sh scripts/bundle-macos.sh       # dist/bloodmoney, dist/BloodMoneyApp, dist/BloodMoney.app
sh scripts/seed-demo.sh          # dist/demo.sqlite, dated relative to today
sh scripts/package-macos.sh      # dist/release: the DMG and ZIP a release carries
```

- `dev` is the default branch, and every push to it that isn't only docs publishes a prerelease. Stable releases come from `production`; see [`docs/releasing.md`](docs/releasing.md).
- `VERSION` in `packages/core/lib.blood` is the only place the version is written.
- Commit subjects follow `type(scope): what changed`, for example `fix(cli): refuse a repeated option`; scopes are the package names, `skill`, `docs`, `scripts` and `ci`.
- Build one binary with `blood build bm.desktop.main -o FILE`; `-o` names a file, not a folder.
- Change docs, `skills/bloodmoney/SKILL.md` and `///` comments in the same commit as the behavior they describe.
- Never test against `~/Library/Application Support/BloodMoney/ledger.sqlite`. Use `--db`, `BLOODMONEY_DB` or the demo ledger. The app upgrades whatever ledger it opens, so opening a real one changes it.

## Repo Map

- **`packages/core`**: money, dates, currencies, exact exchange-rate math and shared types. Pure, `caps: []`.
- **`packages/store`**: the ledger in SQLite: `migrations`, `accounts`, `transactions`, `balances`, `reports`, and `lib` for currencies, rates and ledger creation.
- **`packages/present`**: view models and text tables shared by the CLI and the app. Pure, `caps: []`.
- **`packages/cli`**: the `bloodmoney` command. `args` holds the command table that both parses input and prints help.
- **`packages/desktop`**: the app. One file per screen, plus `state` (data and loading), `update` (every message), `kit` (shared controls), `sheets`, `integration` (skill and CLI install, prompts) and `snapshots` (off-screen screenshots).
- **`skills/bloodmoney/SKILL.md`**: the Agent Skill, copied into the app bundle.

## Invariants

- **Released migrations are frozen.** A ledger stores the checksum of each migration it was built with and refuses to open when one changes. Add a new entry to `migrations()` and pin its checksum in `store_tests.blood`; never edit an old one.
- **Append-only ledger.** Nothing updates or deletes a transaction, amount or snapshot; triggers enforce it. The one allowed update marks postings as reconciled. Corrections are new entries.
- **Every transaction balances.** The base amounts of its postings sum to zero, and all writes of one operation share one `write_tx`.
- **Exact money.** Amounts are `i64` minor units and rates are integer fractions. No floats outside chart geometry; use the checked arithmetic in `core`.
- **Corrections are not spending.** Balance adjustments, transfers and voided entries stay out of income, spending and averages.
- **Never guess.** A selector that matches several accounts or categories is refused with the candidates; an unknown category is refused, not created. Only `id:N` is unambiguous.
- **The CLI is an API.** The `bloodmoney.cli/v1` envelope, error codes and exit codes are stable. A breaking change needs a new schema name and a matching skill.
- **Private by default.** No network access and no telemetry. Keep real ledgers, balances and personal paths out of commits, fixtures and screenshots; use the demo ledger.
- **Two binary names.** The app is `BloodMoneyApp` and the command is `bloodmoney`, because the default macOS file system ignores case.

## Desktop UI

Read [`docs/design-system.md`](docs/design-system.md) before touching a screen. Colors and shared controls come from `kit.blood`, menus never move the layout, and icons are SF Symbols. Interface text is English, in sentence case.

## Verification

- Tests take their services through `provide`: a fixed clock, an in-memory file system and an in-memory SQLite. Never read the real clock, home folder or ledger in a test.
- Desktop tests press real keys and click real coordinates through `ui.Scene`. Add one when you change a shortcut, menu or sheet.
- After a UI change, render every screen in both window sizes and look at the images:

```sh
cp dist/demo.sqlite /tmp/bm-shots.sqlite
BLOODMONEY_DB=/tmp/bm-shots.sqlite dist/BloodMoneyApp --e2e-screenshots /tmp/bm-shots
```

- When a screen shown in the README changes, replace its image in `docs/images/` too.
