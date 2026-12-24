# Roadmap

BloodMoney ships the macOS app, the `bloodmoney` command and the Agent Skill over
one local ledger. This document tracks work that isn't built. Shipped behavior is
in [`docs/README.md`](docs/README.md).

## Deferred

- **Bank statement import:** read a CSV export and match it against entries that
  are already in the ledger.
- **Recurring entries:** rent, salary and subscriptions that come back every month.
- **MCP server:** `bloodmoney mcp`, for clients that can't run the command line.

## Distribution

- Notarize the app, which needs an Apple Developer ID, so a downloaded copy opens
  without **Open Anyway**. See [`docs/releasing.md`](docs/releasing.md).
- Try the first launch on a Mac that has never run BloodMoney or Blood.
