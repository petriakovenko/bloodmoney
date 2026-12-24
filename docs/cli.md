# `bloodmoney` command line

The command reads and writes the ledger file directly, so it works whether or
not the app is running. It is meant for agents and scripts as much as people:
every command except `skill` takes `--json`, and failures have stable codes.

`bloodmoney --help` lists the commands and `bloodmoney COMMAND --help` shows one
command's options. Both print the table that arguments are checked against
(`packages/cli/args.blood`), so the list isn't repeated here.

## Which ledger

1. `--db PATH`
2. `BLOODMONEY_DB`
3. `~/Library/Application Support/BloodMoney/ledger.sqlite`

Only `init` creates a ledger. It uses USD unless `--currency` says otherwise,
and the base currency can't be changed afterwards. Running `init` again changes
no entries. Any command that opens an older ledger first brings it up to the
current schema, as opening the app does.

## Arguments

- **Accounts and categories:** `id:N`, a full name or part of a name. Accounts
  also match by last 4 digits. When several match, the command exits `5` and
  lists them. Only `id:N` can never be ambiguous.
- **Amounts:** `1234.50`, `1,234.50`, `1 234,50` or `42,50`, with no more
  decimals than the currency has. Amounts are in the account's currency; `spend`
  and `income` accept another with `--currency`.
- **Dates:** `YYYY-MM-DD`, today in your time zone when left out.
- **Rates:** `fx set CODE RATE` means 1 CODE = RATE in the base currency. RATE is
  a decimal or a fraction, so `fx set RSD 1/109` keeps "1 USD = 109 RSD" exact.
- **Icons and colors** of a category: `categories add` and `categories style` take
  `--icon` and `--color`. Icons are SF Symbols names from a fixed list; a wrong
  value is refused with the whole list.
- Unknown, repeated and missing options are refused, and nothing is written.

## Confirmation

`balance set`, `tx void`, `accounts archive` and `currencies remove` take
`--dry-run` to preview and need `--yes` to write. Without `--yes` they change
nothing and exit `4`. `balance set` skips the question when the balance is
already right.

## Safe retries

`spend`, `income` and `transfer` take `--idempotency-key KEY`. Repeating a
command with the same key returns the first entry instead of adding another. The
same key with a different account, category or amount fails with
`idempotency-conflict`. An amount entered in another currency isn't compared,
because it may convert differently the second time.

## JSON

With `--json` every result is one line on stdout:

```json
{"schema":"bloodmoney.cli/v1","ok":true,"command":"status","data":{"version":"0.1.0","ledger_name":"Personal","base_currency":"USD","today":"2026-12-24"}}
```

```json
{"schema":"bloodmoney.cli/v1","ok":false,"command":"spend","error":{"code":"not-found","message":"Category not found: Nope"}}
```

- `data` is an object, or an array for lists. The `status` example is shortened.
- `*_minor` fields are integers in minor units: `4250` with `exponent: 2` is 42.50.
- An ID of `0` or an empty string means there is none, such as `to_account_id`
  on a spend.
- Balances are positive for what you have on assets and for what you owe on
  liabilities.
- Accounts are ordered by their value in the base currency, largest first, with
  liabilities after all assets.
- When `balance set` needs `--yes`, `error.details` holds the current balance,
  the target and the difference.

Without `--json`, results go to stdout as text and errors to stderr.

## Exit codes

| Exit | Meaning | `error.code` |
|---:|---|---|
| `0` | Done, or previewed with `--dry-run` | |
| `1` | Refused by the ledger | `not-found`, `duplicate`, `invalid-state`, `reconcile-mismatch`, `fx-rate-missing`, `idempotency-conflict`, `io-error` |
| `2` | Bad command line, amount or date | `invalid-value` |
| `3` | No ledger, or it can't be opened | `no-ledger`, `io-error` |
| `4` | Needs `--yes` | `confirmation-required` |
| `5` | Several accounts or categories match | `ambiguous-account`, `ambiguous-category` |
