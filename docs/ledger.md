# Ledger

How BloodMoney stores money and turns it into the numbers on screen. The schema
is in `packages/store/migrations.blood`.

## Entries

The ledger is double-entry. A **transaction** has a kind, a date, a payee and a
note. Its **postings** say which accounts moved and by how much:

| You record | Your account | Other side |
|---|---|---|
| Spend 42.50 | −42.50 | the category's expense account |
| Income 3,000 | +3,000 | the category's income account |
| Transfer | − on one, + on the other | none |
| Opening balance | + (or − for a debt) | `Equity:Opening` |
| Balance correction | the difference | `Equity:Balance Adjustments` |

Each posting holds `amount_minor` in its account's currency and
`base_amount_minor` in the ledger's base currency. The base amounts of a
transaction always sum to zero.

Amounts are whole numbers of minor units (cents). Inside the ledger a debt is
negative; the app and the command show a liability as a positive amount owed.

## Append-only

Transactions, amounts and balance snapshots are never updated or deleted, and
database triggers refuse attempts to. The only change a posting accepts is being
marked reconciled.

Voiding adds an entry with the opposite amounts and the **same date** as the
original. The month it belonged to is corrected and the current month is left
alone. Both entries are hidden from lists and reports unless you ask for them.

## Balances

An account's balance is the sum of its postings up to a date. Entries dated in
the future are stored but wait for their day.

**Setting a balance** states what the account held at the end of a day. It saves
a snapshot and, when the ledger disagrees, adds one correction on that date.
Later entries still apply on top, so setting a past balance usually leaves
today's balance different from the number you typed.

**Reconciling** compares the ledger with a statement. A match marks the
account's postings up to that date as reconciled. A mismatch reports the
difference and changes nothing.

## Currencies and rates

Every account has one currency. The ledger has one base currency for net worth
and reports, chosen when it is created.

A rate is stored as an exact fraction of the base currency, with a date. An
entry uses the newest rate dated on or before it, or the earliest known rate
when there is none. Setting a rate never changes the base value of entries that
are already recorded.

New USD ledgers start with estimated rates dated `1970-01-01`, so any rate you
set wins. Other base currencies start with no rates, and an amount that needs a
missing rate is refused.

Weak currencies are shown the way people say them, `1 USD = 109 RSD`, and stored
as `1/109`.

A currency can be removed when it isn't the base currency and no account has it,
archived accounts included. Its saved rates go with it. Recorded entries aren't
affected: an amount paid in another currency is stored in the account's own, and
the original stays in the note.

## Reports

- **Net worth** is assets minus liabilities at the rates in force on that day,
  archived accounts included.
- **The net worth chart** values every day at today's rates. It shows money
  moving, not rates being updated, and its last point is today's net worth.
- **Cashflow and categories** use the base value fixed when an entry was
  recorded. Transfers, corrections and voided entries are left out.
- **Average monthly spend** covers up to 12 months that had income or spending.
  The current month counts only when there is no finished one.

## Migrations

Each ledger remembers the checksum of every migration it was built with and
refuses to open when one no longer matches. So a released migration is never
edited, not even its whitespace: schema changes are new entries in
`migrations()`. A test pins the checksums.

The app and the command apply new migrations when they open an older ledger.
Entries and balances stay as they are.

Each write also raises a revision number in the `meta` table. The app checks it
every 1.5 seconds, which is how changes made by the command appear on screen.
