#!/bin/sh
# Fills a ledger with made-up data that ends today: sh scripts/seed-demo.sh [PATH]
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CLI="${BLOODMONEY_CLI:-$ROOT/dist/bloodmoney}"
DB="${1:-$ROOT/dist/demo.sqlite}"
NAME="Demo Personal"

if [ ! -x "$CLI" ]; then
  echo "Building the bloodmoney command first..."
  sh "$ROOT/scripts/bundle-macos.sh"
fi

# Only a ledger this script made may be replaced.
if [ -e "$DB" ]; then
  if ! "$CLI" --db "$DB" status --json 2>/dev/null | grep -q "\"ledger_name\":\"$NAME\""; then
    echo "error: $DB is not a demo ledger, so it is left alone. Pass another path." >&2
    exit 1
  fi
  rm -f "$DB" "$DB-wal" "$DB-shm" "$DB-journal"
fi

bm() { "$CLI" --db "$DB" "$@" >/dev/null; }
# The date N days ago.
ago() { date -v-"$1"d +%Y-%m-%d; }
# The month N months ago, as YYYY-MM.
month() { date -v1d -v-"$1"m +%Y-%m; }
# True when the date has come.
past() { [ "$(echo "$1" | tr -d -)" -le "$(date +%Y%m%d)" ]; }

START="$(month 2)-01"
echo "Seeding demo ledger at $DB..."
bm init --currency USD --name "$NAME"

bm fx set EUR 1.09 --as-of "$START"
bm fx set RSD 10/1085 --as-of "$START"
bm fx set USDT 1.00 --as-of "$START"

bm accounts add "Chase Checking" --currency USD --institution Chase --last4 1234 --opening 3200 --date "$START"
bm accounts add "Sapphire Card" --type liability --currency USD --institution Chase --last4 9911 --opening 420 --date "$START"
bm accounts add "Revolut EUR" --currency EUR --institution Revolut --last4 4410 --opening 1850 --date "$START"
bm accounts add "Cash RSD" --currency RSD --opening 38000 --date "$START"
bm accounts add "Wallet USDT" --currency USDT --opening 1250 --date "$START"

# Every month: rent, power and salary.
for back in 2 1 0; do
  m="$(month $back)"
  if past "$m-02"; then bm spend --account "Chase Checking" --category Housing --amount 1650 --payee "Parkview Apts" --date "$m-02" --note Rent; fi
  if past "$m-04"; then bm spend --account "Chase Checking" --category Utilities --amount "1$((20 + back)).40" --payee "City Power & Net" --date "$m-04"; fi
  if past "$m-05"; then bm income --account "Chase Checking" --category Salary --amount 5400 --payee "Acme Labs" --date "$m-05" --note Payroll; fi
done
# Everyday spending of the two finished months.
bm spend --account "Chase Checking" --category Groceries --amount 410 --payee "Trader Joe's" --date "$(month 2)-14"
bm spend --account "Chase Checking" --category Dining --amount 220 --payee "Restaurants" --date "$(month 2)-22"
bm spend --account "Chase Checking" --category Groceries --amount 465 --payee "Trader Joe's" --date "$(month 1)-10"
bm spend --account "Chase Checking" --category Dining --amount 280 --payee "Restaurants" --date "$(month 1)-12"

# The last three weeks.
bm spend --account "Sapphire Card" --category Groceries --amount 94.20 --payee "Trader Joe's" --date "$(ago 18)" --note "Weekly groceries"
bm spend --account "Sapphire Card" --category Subscriptions --amount 39.99 --payee "OpenCode & Cloud" --date "$(ago 16)"
bm spend --account "Revolut EUR" --category Travel --amount 184.50 --payee "Air Serbia" --date "$(ago 14)" --note "BEG → VIE"
bm income --account "Revolut EUR" --category Freelance --amount 850 --payee "Nordic Studio" --date "$(ago 12)" --note "Design sprint"
bm spend --account "Cash RSD" --category Groceries --amount 4250 --payee "Maxi Market" --date "$(ago 11)"
bm spend --account "Cash RSD" --category Coffee --amount 960 --payee "Kafeterija" --date "$(ago 9)"
bm spend --account "Sapphire Card" --category Shopping --amount 149 --payee "Apple Store" --date "$(ago 7)" --note "USB-C cable & stand"
bm spend --account "Revolut EUR" --category Dining --amount 62 --payee "Cafe Central" --date "$(ago 6)"

# Paid in one currency from an account in another.
bm spend --account "Sapphire Card" --category Dining --amount 5425 --currency RSD --payee "Lorenzo & Kakalamba" --date "$(ago 5)" --note "Dinner in Belgrade"
bm spend --account "Chase Checking" --category Transport --amount 1630 --currency RSD --payee "Car:Go Belgrade" --date "$(ago 3)" --note "Airport ride"
bm spend --account "Sapphire Card" --category Entertainment --amount 24 --currency EUR --payee "Cinema Tickets" --date "$(ago 2)"

bm transfer --from "Chase Checking" --to "Sapphire Card" --amount 500 --date "$(ago 4)" --payee "Card payment"
bm transfer --from "Chase Checking" --to "Revolut EUR" --amount 545 --to-amount 500 --date "$(ago 2)" --payee "Top up EUR"

# Counted the cash, then checked the bank balance.
bm balance set --account "Cash RSD" --to 32000 --date "$(ago 1)" --note "Counted cash in wallet" --yes
minor="$("$CLI" --db "$DB" balance set --account "Chase Checking" --to 0 --dry-run --json | sed -n 's/.*"previous_minor":\(-*[0-9]*\).*/\1/p')"
bm balance reconcile --account "Chase Checking" --to "$(echo "$minor" | awk '{ printf "%.2f", $1 / 100 }')" --note "Bank statement"

echo
"$CLI" --db "$DB" balances
echo
"$CLI" --db "$DB" report cashflow
echo
echo "Open the app with this demo data:"
echo "  open -n --env BLOODMONEY_DB=\"$DB\" \"$ROOT/dist/BloodMoney.app\""
