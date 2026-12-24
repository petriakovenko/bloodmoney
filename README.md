# BloodMoney

BloodMoney is local-first personal accounting for Mac: a native app, a command
line and an agent skill over one ledger file on your disk.

<img src="docs/images/overview.png" width="800" alt="BloodMoney overview: net worth, this month and average monthly spend, a 30-day net worth chart beside the largest accounts, then recent activity and spending by category">

## How it works

- add your accounts with what is in them today, each in its own currency
- press ⌘N and type what you spent, earned or moved
- when an account drifts from the bank, set its real balance; the difference is
  kept as a correction and never counts as spending
- or tell your coding agent "I spent 42.50 at Trader Joe's" and let it do the typing

Nothing leaves your machine: there is no account, no cloud and no telemetry.

## What it does

- Overview puts net worth, this month, a 30-day chart you can hover, your largest
  accounts, recent activity and spending by category on one page
- pay in any currency from any account: 2,180 RSD on a USD card is converted at
  your rate, and the original amount stays in the note
- transfers between currencies can record what actually arrived
- Ledger searches and filters every entry by text, kind and date
- entries are never edited or deleted; voiding one adds the opposite entry
- Reconcile checks an account against a bank statement and changes no amounts
- rename an account at any time; its balance and history stay
- every category has an icon and a color; add your own categories and restyle any
- add currencies next to the built-in ones (USD, EUR, RSD, USDT, GBP, CHF, BTC),
  and remove those no account uses
- exchange rates are yours to set, by hand or with a prompt for your agent

Quick entry and Ledger:

<img src="docs/images/quick-entry.png" width="600" alt="Quick entry: 2,180 RSD paid from a USD account, with the converted amount shown under it">

<img src="docs/images/ledger.png" width="600" alt="Ledger: search, filters by kind and date, and one entry asking to confirm a void">

## Install

You need macOS 15 or later on Apple silicon.

```sh
curl -fsSL https://raw.githubusercontent.com/petriakovenko/bloodmoney/dev/scripts/install.sh | sh
```

This puts the newest release in Applications. Run it again to update; your ledger
stays as it is.

Use the command, not the ZIP on the Releases page. BloodMoney isn't notarized by
Apple, so macOS refuses to open a copy downloaded with a browser and says
“BloodMoney” Not Opened. If you already have one, choose **Done** and run the
command: it replaces that copy.

The first launch creates a ledger in USD. For another base currency, create it
from the command line before you open the app, because the base can't be changed
later:

```sh
/Applications/BloodMoney.app/Contents/MacOS/bloodmoney init --currency EUR
```

## Build from source

You also need Xcode Command Line Tools 16.3 or newer and
[Blood](https://github.com/anomalyco/blood#get-started).

```sh
sh scripts/bundle-macos.sh      # dist/BloodMoney.app and dist/bloodmoney
open dist/BloodMoney.app
```

## Try it with demo data

```sh
sh scripts/seed-demo.sh         # writes dist/demo.sqlite
open -n --env BLOODMONEY_DB="$PWD/dist/demo.sqlite" dist/BloodMoney.app
```

Run both from a checkout you have built. The script only ever replaces a demo ledger.

## Command line

`bloodmoney` works on the same ledger whether or not the app is open, and the
app shows its changes within two seconds. In the app, choose **Agent →
Command-line tool → Link** to put it at `~/.local/bin/bloodmoney`.

```sh
bloodmoney accounts add "Chase Checking" --opening 5000
bloodmoney spend --account "Chase Checking" --category Groceries --amount 42.50 --payee "Trader Joe's"
bloodmoney balance set --account "Chase Checking" --to 4900 --dry-run
bloodmoney balances
bloodmoney report cashflow
```

`bloodmoney --help` lists every command. Each one takes `--json` and exits with
a stable code; see [`docs/cli.md`](docs/cli.md).

## Agents

Open **Agent** in the app and choose **Install** next to OpenCode, Claude Code or
Codex, or **Install all**. Restart the agent and ask about your money in plain
words. The [skill](skills/bloodmoney/SKILL.md) has the agent preview balance
changes and voids, and ask you before making them. Codex runs commands in a
sandbox that can't open the ledger, so it asks to run them outside it.

The same screen has prompts to copy, such as one that looks up today's exchange
rates and saves them to your ledger.

## Your data

The ledger is one SQLite file:
`~/Library/Application Support/BloodMoney/ledger.sqlite`. `--db PATH` or
`BLOODMONEY_DB` points the command line at another one; the app reads
`BLOODMONEY_DB`.

To back it up, even while the app is open:

```sh
sqlite3 "$HOME/Library/Application Support/BloodMoney/ledger.sqlite" ".backup 'ledger-backup.sqlite'"
```

Copying the file by hand can miss the newest entries, which may still be in the
`-wal` file next to it.

More docs are in [`docs/`](docs/README.md).

MIT licensed.
