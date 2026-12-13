# Implementation plan and status

Built against the backend on `development` at the merge of PR #35 (workspace layout), which
includes PR #29 (automatic escrow release and daily clearing, PRP routes) and PR #32 (Identity and
runtime update). `docs/openapi.json` was exported from that API on 2026-12-13.

## Screens

- [x] 01 Sign in: split screen, invalid / rate-limited / unavailable / session-expired states, password toggle
- [x] 02 Overview (finance operator, auditor): currency ledger switch, backend-computed KPIs, recent settlements, requires attention
- [x] 03 Settlements: currency filter, pagination, payee view of own allocations, integrator "New settlement"
- [x] 04 Settlement detail: distribution breakdown from the stored trace, calculation details, configuration versions, journal verification (replay), escrow holds, full refund (integrator) with blocked and refunded states
- [x] 05 Escrow: status tabs with counts, release dialog, release of all due holds
- [x] 06 Clearing & payouts: batch list, prepare dialog, CSV export and download, simulated bank confirmation, stepper, instructions
- [x] 07 Reports: trial balance, account balances, journal register, payee statements, payout instructions, batch summary; filters; immutable CSV export with download and copy
- [x] 08 Administration: participant registration and lookup; fee profile and regional rule editors (draft, edit, validate, publish, new version); regions and deduction types
- [x] 09 Payee overview: own available, escrow and reserved; latest allocation
- [x] Not designed, built from the patterns: audit history, clearing batch list, payee statements, new settlement, configuration editors, loading skeletons, empty and error states
- [x] Responsive: sidebar at 1024px and above; bottom tab bar with "More" and bottom-sheet dialogs below; dark mode

## Pages added after the designs

- [x] Settlement calculation trace (`/settlements/:id/trace`): every stored step with base, rate, exact fraction and rounding; payees see only their own lines
- [x] Escrow hold (`/escrow/holds/:id`): amount, due date, lifecycle timeline, release
- [x] Ledger account (`/ledger/accounts/:id`): finalized debits and credits, balance, reserved and available; linked from reports and participants
- [x] Participant (`/admin/participants/:id`): status, payout eligibility, ledger accounts, report shortcuts (replaces the accounts dialog)
- [x] Fee profile and regional rule versions (`/admin/profiles/:id/view`, `/admin/rules/:id/view`): read-only terms, worked examples, version history; published versions open here instead of the editor
- [x] Workspace home (`/`) for admins, integrators and schedulers: shortcuts, recent settlements, drafts awaiting publication
- [x] Your account (`/account`): identity, roles, permission list, session time left, theme
- [x] Help (`/help`): role guides, the distribution waterfall, the clearing cycle and a searchable glossary (`src/features/help/helpContent.ts`; the same content as `docs/user-guide.md`)

## Updated for the current backend (PR #29)

- [x] Escrow lists every hold with `GET /v1/escrow` (pages of 100, up to 1,000 holds): status tabs with real counts, due holds first, trade IDs as references
- [x] Due-count badge on the sidebar's Escrow item (design 02/05) and a due-hold count per currency in the overview's "Requires attention"
- [x] Account register tab in Reports (`GET /v1/ledger/accounts`): opening balance, debits, credits and closing balance per account for a UTC period
- [x] Trial balance accepts a UTC period
- [x] Help, user guide and the Clearing page explain the default automation: due holds released every minute, the daily batch prepared at 00:05 UTC
- [x] Default API target is the Docker Compose API (`http://localhost:8080`); the exported OpenAPI document no longer records the local server URL

## Usability polish

- [x] A refresh button with the last-loaded time on data pages (`Page refreshable`)
- [x] Copy buttons on IDs, hashes and correlation IDs (`CopyButton`, `IdValue`); long IDs wrap only at hyphens
- [x] Open a settlement or hold by a pasted ID (`FindById`), because the API has no search
- [x] Cross-links: report rows to accounts, participants and batches; audit targets to their records; batches to their reports; reports accept `currency`, `batchId` and `partyId` in the URL
- [x] Audit history shows readable event names (`src/features/audit/auditOperations.ts`)
- [x] New settlement remembers the last fee profile, region and currency, and can generate a trade ID
- [x] Empty states offer the next action (for example "Submit your first trade")

## Visual refresh (after the designs)

The design hand-off defined the screens and flows; its look (cream background, teal and copper, three display
fonts, labels above every title, filled pills) was replaced with a quieter style. See "Visual style" in `CLAUDE.md`.

- [x] Neutral light and dark palette with one ink-blue accent; status colours only in badges (`src/styles/index.css`)
- [x] Geist and Geist Mono instead of Atkinson Hyperlegible, Commissioner and Fragment Mono; amounts in the sans font
- [x] Own logo mark (two equal bars: debits equal credits) and favicon
- [x] Page titles in the content area with breadcrumbs on detail pages; the role eyebrows, the desktop top bar and
      the back arrows are gone. Theme switch next to Help in the sidebar, in the top bar on phones
- [x] Simple centred sign-in instead of the split-screen brand panel
- [x] Quieter components: underline tabs with counts, dot badges, compact search field, outline row actions,
      hairline cards; filler and info lines removed from the pages
- [x] Escrow statuses read Due, Held, Released and Refunded; the clearing batch page leads with "Batch #CB-…",
      Export CSV and Confirm bank payment

## Verification done

- `npm run build`, `npm run lint` and `npm run test` pass; CI (`../.github/workflows/frontend-ci.yml`)
  runs the same steps and checks that the generated client matches `docs/openapi.json`.
- Every screen was compared with the design screenshots at 1440px and 390px, and after the visual refresh
  checked again for every role at 1440px and 390px, light and dark.
- The added pages were checked at 1440px and 390px, light and dark, against the current API
  (PR #35) on a throwaway database loaded with demo data: a month of settlements in three
  currencies, refunds, holds in every state and batches in every state. The schedulers were
  turned off for these checks so that due holds stayed visible.
- Every operation in `docs/openapi.json` is called by the UI, except the duplicate payee-statement
  route and report export metadata (the export itself returns it).
- The workflows were run through the UI against the real API: register a participant; create,
  validate and publish a fee profile; submit a trade (backend split 7.55 / 30.00 / 212.45 with
  escrow 21.24 and payable 191.21); refund it; release a due hold; prepare, export and confirm a
  clearing batch; export a report.

## API gaps (the API wins; the UI adapts instead of inventing data)

1. **The escrow list has no status filter or count.** `GET /v1/escrow` pages by due date (at most
   100 a page). The Escrow page reads up to 1,000 holds and filters, counts and sorts them in the
   browser (records, not money), and says so when there are more. Hold responses have no trade
   ID, so the table reads the settlements of the visible rows for their references.
2. **No aggregate "available for payout" or "held in escrow" across payees.** Summing per-account
   rows in the browser would be client-side money arithmetic. The operator overview shows
   backend totals instead: confirmed payouts this month (batch summary), reserved for payout
   (account-balances total) and the trial balance.
3. **The settlement list has no status, seller or text search.** The design's search box, status
   filter and seller column are not offered. Refund status is shown on the detail page
   (`GET /v1/settlements/{id}/refund`, where 404 means no refund).
4. **Party names are only readable by Admin and Auditor.** Finance, integrators and payees see
   short party IDs ("Party 625ef6d0"); Admin and Auditor see names and can open the participant page.
5. **Participant registration has no type or ledger currency.** The backend creates payable and
   escrow accounts in every currency. "Payout eligibility" maps to `payoutEligible`.
6. **Integrators cannot list fee profiles, regions or parties.** The new-settlement form takes the
   stable profile ID, corporate code, region code and party IDs as validated text. Admins see the
   stable profile ID on each profile card to pass on.
7. **OpenAPI omits some response bodies:** draft create and update (typed in `src/api/configuration.ts`),
   CSV downloads and the simulated statement (`src/api/files.ts`).
8. **No released-at time on holds.** Released holds show the end of their hold period.
9. **Session timeout.** The design mentions 15 minutes of inactivity; the backend issues fixed
   30-minute tokens with no refresh, so the expired message says that.
10. **Payee/operator view switch.** It was a design preview, so it is not built: the view follows
    the signed-in identity's roles.
11. **No CORS.** The app must be served from the same origin as the API (Vite proxy in
    development, a reverse proxy in production).
12. **No identity names.** `publishedBy` and audit actors are identity IDs and there is no endpoint
    to read an identity, so the UI shows the short ID ("user fdec022e") with the full ID on hover.
13. **The account balance endpoint has no party, type, reserved or available amount.** The ledger account
    page combines `GET /v1/ledger/accounts/{accountId}/balance` with the account's row in the
    account-balances report (up to 1000 rows; narrowed by the `partyId` query parameter when the
    linking page passes it).

## Possible follow-ups

- Backend: a status filter and counts on `GET /v1/escrow`, the trade ID and a released-at time on holds, and party names in settlement responses.
- Backend: add the missing response schemas to OpenAPI, so every call uses the generated client.
- Frontend: browser end-to-end tests (Playwright) for the UI workflows above.
- Frontend: CSV export of the account register once the API offers it (the register has no export endpoint).
