# Design system

The app is drawn with Blood's `ui` package. Its look follows
[Hex](https://github.com/anomalyco/hex): a dark sidebar, one quiet content
column and a single accent color. It is dark only.

Everything shared lives in `packages/desktop/kit.blood`: the palette, sizes,
buttons, fields, menus and sheets. Look there before drawing anything by hand.

## Rules

1. **Palette colors only.** Screens take colors from `Palette`. Add a named color
   there instead of writing a literal in a screen. The chart's grid and hover
   shading in `overview.blood` are the one exception.
2. **Accent means act.** The red accent marks a screen's main action and a
   confirmation that is waiting for a click. Green is money in or a healthy
   state, amber a correction or something to set up, light red money out, money
   owed or an error.
3. **Menus never move the layout.** A dropdown opens over the page, right under
   its field. Clicking outside or pressing Esc closes the menu and nothing else.
4. **SF Symbols for icons.** Use `draw_icon`. Give icon-only buttons a name for
   VoiceOver through `icon_btn`.
5. **Long text wraps in the ledger.** There is no detail view, so payees and
   notes are never cut. Fields, menus and the cards on Overview keep to one line.
6. **Digits line up.** Amounts, rates and counts use the tabular face.
7. **Say what happened.** A success message leaves after 4 seconds; an error
   stays until it is dismissed. A mistake in a sheet keeps the sheet open and is
   explained there.
8. **Ask before undoing.** Voiding an entry and removing a currency take a second
   click in the same row.
9. **One grid on Overview.** Three equal columns; a card takes one or two. Cards
   side by side have the same height and their titles inside, on one line.

10. **Category colors belong to categories.** Money spent or received shows its
    category as a tile: an icon on a faint tint of the same color, and the same
    color in its spending bar. Transfers and corrections get a gray tile. Use
    `draw_category_tile` and `draw_tx_tile`; the icons and colors on offer are in
    `packages/core`.

Text is English in sentence case, without exclamation marks.

## Keyboard

| Keys | Action |
|---|---|
| ⌘N | Quick entry |
| ⌘1 to ⌘5 | Overview, Ledger, Balances, Currencies, Agent |
| ⌘, | Agent |
| ⌘↵ | Save the open sheet |
| Esc | Close the menu, sheet, rate editor, question in a row or message, whichever is on top |

An open sheet or menu silences the window's own shortcuts.

## Sizes

The window opens at 1120×740 and shrinks to 900×600. Every screen has to work at
both, with long account names and amounts in the billions.

## Screenshots

`--e2e-screenshots DIR` drives the real window off screen and saves every screen
and sheet at both sizes, into `DIR/normal` and `DIR/small`. The scenes are in
`packages/desktop/snapshots.blood`; add one with each new screen or sheet.

```sh
cp dist/demo.sqlite /tmp/bm-shots.sqlite
BLOODMONEY_DB=/tmp/bm-shots.sqlite dist/BloodMoneyApp --e2e-screenshots /tmp/bm-shots
```

The images in `docs/images/` are `01-overview`, `04-ledger-void` and
`10-quick-entry` from `normal/`, scaled to 1600 pixels wide.
