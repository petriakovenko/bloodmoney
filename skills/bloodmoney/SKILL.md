---
name: bloodmoney
description: Read and update the local BloodMoney personal accounting ledger — check balances, record spends, incomes, transfers, multi-currency FX rates (USD, EUR, RSD, USDT, etc.), update or reconcile account balances, and run cashflow or category reports. Use when asked about personal balances, expenses, income, net worth, or recording transactions. Everything is local; BloodMoney has no cloud service.
---

# BloodMoney

BloodMoney is a local-first personal accounting app. The
`bloodmoney` command reads and writes a local SQLite double-entry ledger on this
machine (`~/Library/Application Support/BloodMoney/ledger.sqlite` by default, or
`--db PATH` / `BLOODMONEY_DB`). It never sends financial data anywhere.

Read commands never change the ledger or launch the desktop app. When the app is
open, writes from the command show up in it within two seconds.

## Check what is installed

```sh
bloodmoney --version
bloodmoney status --json
```

If `bloodmoney` is not on `PATH`, check if `dist/bloodmoney` or
`/Applications/BloodMoney.app/Contents/MacOS/bloodmoney` exists, or ask the user
before linking `~/.local/bin/bloodmoney`.

If `status --json` exits `3` with `no-ledger`, do **not** run `bloodmoney init`
unless the user explicitly asks to initialize a new ledger.

If a command fails with `io-error` and `Can't open the ledger`, your sandbox is
most likely blocking the ledger's folder; Codex does this even for commands that
only read. Ask the user to let the same command run outside the sandbox. Don't
work around it with `init`, a copy of the ledger or another `--db`.

## The agent loop

1. Orient with `bloodmoney status --json` (gives `today`, `base_currency`, counts).
2. Resolve exact accounts and categories (`accounts list --json`, `categories list --json`), then pass them as `id:N`.
3. Always pass `--json` when reading or writing so you parse the versioned envelope (`bloodmoney.cli/v1`).
4. For consequential writes (`balance set`, `tx void`, `accounts archive`, `currencies remove`), preview first (`--dry-run`) and pass `--yes` **only** after the user explicitly confirms.
5. For `spend`, `income`, and `transfer`, pass a unique `--idempotency-key` so retries never duplicate money movement.
6. Report the exact amount, currency, account, category, date, transaction ID, and provenance (manual vs adjustment).

## How arguments are read

- **Accounts and categories** are given as `id:N`, a full name, or part of a name. An account can also be given by its last 4 digits. Only `id:N` can never be ambiguous, so use it once you know the ID: a bare number may match an ID, a name or the last 4 digits, and is refused when those are different accounts.
- **Amounts** may be written `1234.50`, `1,234.50`, `1 234,50` or `42,50`. `1,234` means one thousand two hundred thirty-four; for currencies with three or more decimals (BTC) it is refused as ambiguous. Prefer plain `1234.50`.
- **Dates** are `YYYY-MM-DD` and default to today in the user's time zone. An entry dated in the future is stored, but balances and net worth ignore it until that day.
- Unknown, repeated or missing options are refused with exit `2`; nothing is written. `bloodmoney COMMAND --help` shows what a command accepts.
- JSON amounts are integers in minor units: `amount_minor: 4250` with `exponent: 2` is 42.50.

## Read the ledger

```sh
bloodmoney balances --json
bloodmoney balances --as-of 2026-12-15 --json
bloodmoney accounts list --json
bloodmoney categories list --kind expense --json
bloodmoney tx list --limit 25 --json
bloodmoney tx list --account "Chase Checking" --kind spend --from 2026-12-01 --to 2026-12-31 --json
bloodmoney tx search "Trader Joe" --json
bloodmoney tx show 42 --json
bloodmoney report cashflow --from 2026-12-01 --to 2026-12-31 --json
bloodmoney report category --kind expense --from 2026-12-01 --to 2026-12-31 --json
bloodmoney report networth --json
bloodmoney report monthly-avg --json
bloodmoney currencies list --json
bloodmoney fx list --json
```

- Account balances are **natural-positive**: assets show what you hold; liabilities (credit cards/loans) show what you owe. Net worth is `assets - liabilities` in the ledger's base currency.
- Cashflow and category reports exclude transfers, voided entries and balance adjustments (`adjustment_minor` reports those separately). They cover the current month unless `--from`/`--to` say otherwise.
- `report monthly-avg` averages finished months only (up to 12, see `from_month`, `to_month`, `months_counted`). When there is only the current month, it uses that and sets `partial: true`; say so when you report it.
- `fx list` rates with `source: "seed"` are built-in estimates the user has never updated. Mention that when a converted total matters.

## Record spends, incomes, and transfers

```sh
bloodmoney spend \
  --account "Chase Checking" --category "Groceries" \
  --amount 42.50 --payee "Trader Joe's" --date 2026-12-24 \
  --idempotency-key "spend-20261224-tj-4250" --json

# Cross-currency spend (e.g. paid 2,180 RSD using a USD card — converted at the stored rate; the RSD amount is kept in the note)
bloodmoney spend \
  --account "Chase Checking" --category "Dining" \
  --amount 2180.00 --currency RSD --payee "Belgrade Bistro" --json

bloodmoney income \
  --account "Chase Checking" --category "Salary" \
  --amount 3000.00 --payee "Acme Corp" --date 2026-12-15 \
  --idempotency-key "inc-20261215-salary" --json

bloodmoney transfer \
  --from "Chase Checking" --to "Revolut EUR" \
  --amount 500.00 --to-amount 454.55 --date 2026-12-24 \
  --idempotency-key "xfer-20261224-500" --json
```

- An amount may not have more decimals than its currency (2 for USD/EUR/RSD/USDT, 8 for BTC). Without `--currency` it is in the account's own currency.
- Repeating a command with the same `--idempotency-key` returns the first entry instead of adding another. The same key with different details is refused with `idempotency-conflict`: use a new key for a new entry.
- Without `--category` the entry goes to `Uncategorized` (or `Other Income`). An unknown category is refused, never created.
- Transfers require two distinct accounts and never count as spending or income. For cross-currency transfers, pass `--to-amount` when you know the exact received amount; otherwise BloodMoney converts using the stored FX rate.
- `tx add spend|income|transfer ...` is an alias for `spend|income|transfer`.

## Record current balances and reconcile

```sh
# 1. Preview the equity adjustment first (no write)
bloodmoney balance set --account "Chase Checking" --to 5120.40 --dry-run --json

# 2. Commit only after the user confirms the computed delta
bloodmoney balance set --account "Chase Checking" --to 5120.40 --note "bank app check" --yes --json

# Strict statement reconciliation (succeeds ONLY on exact match; never adjusts)
bloodmoney balance reconcile --account "Chase Checking" --to 5120.40 --date 2026-12-24 --json
```

- `balance set` records a `balance_snapshots` checkpoint and appends a labeled `Equity:Balance Adjustments` entry for any non-zero delta. It never deletes or rewrites past transactions and does not distort spending reports.
- With `--date` in the past, `--to` is the balance at the end of that day. Entries after it still count, so today's balance is usually different from `--to`.
- `balance reconcile` checks exact agreement up to `--date` and marks entries reconciled. On mismatch it exits `1` with `reconcile-mismatch`, and the message names both amounts and the difference. Never paper over a mismatch with `balance set` without asking the user.

## Accounts, categories, and multi-currency FX

```sh
bloodmoney accounts add "Revolut EUR" --type asset --currency EUR --institution "Revolut" --opening 1000.00 --json
bloodmoney accounts add "Cash RSD" --type asset --currency RSD --opening 25000.00 --json
bloodmoney accounts add "Wallet USDT" --type asset --currency USDT --opening 500.00 --json
bloodmoney accounts rename "Chase Checking" "Chase Joint" --json
bloodmoney categories add "Pet Care" --kind expense --group "Lifestyle" --icon pawprint --color violet --json
bloodmoney categories style "Pet Care" --color teal --json
bloodmoney fx set EUR 1.10 --json
bloodmoney fx set RSD 1/109 --json
bloodmoney currencies add TRY --exponent 2 --symbol "₺" --name "Turkish Lira" --kind fiat --json
bloodmoney currencies remove CHF --dry-run --json
```

- `accounts rename ACCOUNT NAME` changes only the name; the ID, balance and history stay. Use it when the user wants another name, never a new account. A name that another account has, archived ones included, is refused with `duplicate`.
- Every category has an icon and a color in the app. When you add one, pick a fitting `--icon` and `--color`; `categories style CATEGORY` changes them later. Colors: `blue`, `teal`, `green`, `lime`, `yellow`, `orange`, `pink`, `violet`, `gray`. Icons are SF Symbols names from a fixed list (`cart`, `house`, `car`, `pawprint`, `gift`, `dumbbell`…); an unknown one is refused with the whole list. Restyle a category only when the user asks.
- `currencies remove CODE` deletes a currency and its saved rates. The base currency and any currency an account has, archived ones included, are refused with `invalid-state`, and the message names the accounts. Never archive an account or move money to get around that.

## Voiding a transaction (append-only)

BloodMoney never deletes transactions. Voiding adds an opposite entry with the same
date as the original, so the month it belonged to is corrected and the current
month is not touched. Both disappear from lists and reports unless
`--include-voided` is given.

```sh
bloodmoney tx void 14 --dry-run --json
bloodmoney tx void 14 --note "duplicate entry" --yes --json
```

Entries can't be edited: to correct one, void it and record it again.

## Golden workflows

### "I spent $42.50 at Trader Joe's"
1. Check `status --json` for `today`.
2. Resolve the account (ask if ambiguous or not specified and multiple accounts exist).
3. Resolve the category (e.g. `Groceries`; check `categories list --kind expense --json`; never silently invent a category).
4. Run `bloodmoney spend ... --idempotency-key ... --json`.
5. Confirm with the transaction ID, amount, account, category, and date.

### "My Chase checking is $5,120.40"
1. Run `bloodmoney balance set --account "Chase Checking" --to 5120.40 --dry-run --json`.
2. Tell the user the current book balance and computed delta (e.g., "Ledger shows $5,243.85; setting $5,120.40 adds a -$123.45 equity balance adjustment — not spending. Record it?").
3. Only after explicit approval, run with `--yes`.

### "Update my exchange rates to current market rates"
1. Run `bloodmoney status --json` and `bloodmoney currencies list --json` to see the base currency and all active non-base currencies.
2. Fetch current market exchange rates (e.g. via web search) for each requested quote currency expressed as `1 QUOTE = RATE BASE` (for example, if `1 USD = 108.5 RSD`, pass `10/1085` or `0.009217`; if `1 EUR = 1.09 USD`, pass `1.09`; if `1 USDT = 1.00 USD`, pass `1.00`).
3. Run `bloodmoney fx set <CODE> <RATE> --json` for each currency.
4. Run `bloodmoney balances --json` and report the updated rates and recalculated net worth.

### "How much did I spend on food this month?"
1. Read `today` from `status --json` and compute the calendar month bounds (`YYYY-MM-01` .. `YYYY-MM-last`).
2. Run `bloodmoney report category --kind expense --from ... --to ... --json`.
3. Report the total, relevant categories (e.g. Groceries, Dining, Coffee), date range, and transaction count. Note that transfers and balance adjustments are excluded.

## Exit codes

| Exit | Meaning | Action |
|---:|---|---|
| `0` | Success (including `--dry-run`) | Parse `data` |
| `1` | Refused by the ledger (`not-found`, `duplicate`, `invalid-state`, `reconcile-mismatch`, `fx-rate-missing`, `idempotency-conflict`) | Report clearly to user |
| `2` | Unknown option, missing argument, malformed amount or date (`invalid-value`) | Fix the arguments; the message says which |
| `3` | No ledger there or it can't be opened (`no-ledger`, `io-error`) | Ask before running `init` |
| `4` | Confirmation required (`--yes`) | Show preview/delta, ask user, retry with `--yes` only if approved |
| `5` | Several accounts or categories match (`ambiguous-account`, `ambiguous-category`) | Ask the user which one, then use `id:N` |

## Rules

- **Local only.** Never upload, copy, or paste ledger contents, balances, or transactions to external services unless the user explicitly asks for that transfer.
- **Never edit the SQLite file directly.** Always go through `bloodmoney`.
- **Read before write; write only when asked.** Questions ("how much did I spend?") never modify the ledger.
- **Never guess an account or invent categories.** If ambiguous (or exit `5`), ask the user.
- **Never pass `--yes` without explicit user confirmation** for `balance set`, `tx void`, or `accounts archive`.
- **Balance adjustments are labeled adjustments.** Never hide missing transactions or reconcile discrepancies behind `balance set` without the user's approval.
- **Exact money only.** Use exact decimal strings, never floating-point rounding; respect each account's currency.
- **Always report provenance** (manual entry, opening balance, balance adjustment, or reconciled).