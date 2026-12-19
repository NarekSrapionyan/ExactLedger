# ExactLedger — web design handoff

Reference designs for the ExactLedger React application, adapted from the iOS designs in Stitch. For setup and the current application, see the [Frontend guide](../../../README.md).

## What's in this folder

```
exactledger-web-design/
├── README.md               ← this file: screens, routes, states, rules
├── design-system.md        ← original design system (colors, type, spacing, voice rules)
├── shared/
│   ├── tokens.css          ← all design tokens as CSS variables, light + dark
│   └── tailwind.config.js  ← Tailwind v3 config that reads those variables
├── web/                    ← desktop designs (the main target)
│   ├── 01-sign-in.html … 09-payee-overview.html
│   └── screenshots/        ← 1440px renders, incl. states, dialogs and dark mode
└── mobile/                 ← original iOS designs (390px), reference for small screens
    ├── 01-sign-in.html … 09-payee-overview.html
    └── screenshots/
```

Each screen is a **PNG + HTML pair with the same name**. Use the PNG as the visual target and the HTML for exact
values (classes, spacing, colors). The HTML is a reference mockup, **not production code**: rebuild it as React
components; don't paste it.

`shared/tokens.css` and `shared/tailwind.config.js` *can* be copied straight into the React project
(`src/styles/tokens.css` and the project root). Colors use CSS variables, so dark mode is just the `dark` class on `<html>`.

Open any `web/*.html` in a browser to click through the prototype (needs internet for the Tailwind CDN and Google Fonts).
Query params preview states: `?state=…`, `?dialog=…`, `?theme=dark` (listed per screen below).

## Screens

| # | Web design | Route | Mobile reference | States and dialogs (PNG in `web/screenshots/`) |
|---|---|---|---|---|
| 01 | `01-sign-in` | `/login` | `01-sign-in` | `--invalid`, `--expired`; loading = button shows spinner + "Verifying session…" (`?state=loading`) |
| 02 | `02-overview` | `/` | `02-overview` | `--dark` |
| 03 | `03-settlements` | `/settlements` | `03-settlements` | `--empty`, `--error` |
| 04 | `04-settlement-detail` | `/settlements/:id` | `04-settlement-detail` | `--refund-dialog`, `--refund-blocked`, `--dark`; success = `?state=refunded` |
| 05 | `05-escrow` | `/escrow` | `05-escrow` | `--release-dialog` |
| 06 | `06-clearing-payouts` | `/clearing/:batchId` | `06-clearing-payouts` | `--confirm-dialog` |
| 07 | `07-reports` | `/reports` (`?type=trial-balance`) | `07-reports` | `--export-dialog` |
| 08 | `08-administration` | `/admin` | `08-more-administration` | — |
| 09 | `09-payee-overview` | `/` for payee role | `09-payee-overview` | — |

## App shell (desktop)

- **Left sidebar, 248px, fixed:** logo; main nav (Overview, Settlements, Escrow with due-count badge, Clearing & payouts,
  Reports); "Operations & admin" group (Administration, Audit history); user block at the bottom with sign-out.
- **Top bar, 64px, sticky:** eyebrow (role or context) + page title on the left; page actions + theme toggle on the right.
  Detail pages show a back arrow.
- **Content:** max width 1280px, 32px side padding, 20px gaps between cards.
- **Payee role** gets a 4-item sidebar: Overview, Settlements, Escrow, Statements. The sidebar is driven by role.

## Responsive behaviour

- **≥ 1024px:** use the `web/` designs.
- **< 1024px:** use the `mobile/` designs: hide the sidebar and show the bottom tab bar (5 tabs for operators, 4 for payees,
  where "More" holds Clearing batches, Audit history, Administration and Sign out). Dialogs become bottom sheets.
- Cards in 12-column grids collapse to a single column below `xl` (1280px) where noted in the HTML (`xl:col-span-*`).

## What changed from iOS to web

| iOS | Web |
|---|---|
| Bottom tab bar | Left sidebar |
| "More" tab | Split up: Clearing & payouts and Audit history are in the sidebar; admin forms are an "Administration" page; Sign out is in the user block |
| Card lists (settlements, escrow, payout instructions, accounts) | Data tables with column headers and pagination |
| Accordions on settlement detail | Always-expanded cards in a right-hand column |
| Bottom sheets (release, refund, confirm) | Centered modal dialogs (Esc and backdrop click close) |
| iOS share sheet for CSV export | "Export report" dialog with **Download CSV** and **Copy to clipboard** (no Mail option) |
| "Preview authentication states" pills / "State: Data" toggle | Removed from the UI; these were design previews. Use `?state=` in the mockups instead |
| Sign-in single column | Split screen: brand panel on the left, form on the right |

## Navigation map

- Sign in → Overview (operator) or Payee overview (payee).
- Overview: "See all" → Settlements; settlement row → Settlement detail; "3 due escrow holds" → Escrow;
  "Clearing batch #CB-409" → Clearing & payouts; "Payee view" ↔ "Operator view" switches the role preview.
- Settlements row → Settlement detail. Escrow "Settlement" column → Settlement detail.
- Escrow "Release hold" → release dialog. Settlement detail "Request full refund" → refund dialog.
  Clearing "Simulated bank confirmation" → confirm dialog. Reports "Export CSV" → export dialog.

## Product rules (from design-system.md, must hold everywhere)

- **Never combine currencies.** USD, JPY and KWD are separate ledgers; no totals across them.
- **Currency precision:** USD 2 decimals (`USD 250.00`), JPY 0 (`JPY 42,800`), KWD 3 (`KWD 124.500`). Format as `CUR amount`.
  Write one `formatMoney(amount, currency)` helper and use it everywhere.
- **Tabular numerals** for all money, percentages, timestamps and ledger columns (`tabular-nums`).
- Money in Atkinson Hyperlegible (`font-headline`), UI text in Commissioner (`font-body`/`font-label`),
  references and IDs in Fragment Mono (`font-mono`).
- Semantic colors (success, warning, error) are always paired with a text label or icon.
- Simulated clearing is always labelled "Simulated bank confirmation"; exporting a CSV never implies money moved.
- Nested beneficiary allocations (escrow and payable under the seller allocation) are part of the parent amount, not extra.
- Sentence case for all headings, labels and buttons. Calm, factual copy; no exclamation marks.

## Screens beyond the original designs

These screens are outside the original mockups. The application uses the same shell, table, card, badge and dialog patterns for them:

- Audit history page (table of events)
- Clearing batches list (table of batches → links to `/clearing/:batchId`)
- Reports tabs other than Trial balance: Account balances, Journal register, Payee statements
- Payee pages: Settlements, Escrow, Statements (same as operator tables, filtered to the payee's own allocation)
- Loading skeletons for tables and KPI cards

## Data in the mockups

All numbers, names and references are sample data. The real values come from the ASP.NET API.
Where the API and these designs disagree on fields, the API wins: flag the gap rather than inventing data.

## Getting it into Figma (optional)

Figma can't open HTML directly. The **html.to.design** Figma plugin converts a web page into editable Figma layers.
It imports by URL, so either host the `web/` folder somewhere (GitHub Pages, Netlify drop) or use the plugin's
browser extension on the page open locally. Import one screen per frame. Figma is not needed for Claude Code,
which works directly from the PNG + HTML pairs.
