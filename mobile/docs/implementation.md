# Mobile implementation guide

The native SwiftUI client implements authentication, Overview, Settlements (with stored detail and calculation trace), Escrow, Reports, Statements, Clearing, report CSV exports, settlement configuration, and role-aware bottom navigation using the existing ExactLedger REST API. Successful authentication opens the Overview tab; account details and sign-out are available from Overview and More. This implementation changes only mobile code and requires no new backend endpoints.

## Structure

The app uses folders/Xcode groups in a single application target, not separate layer packages:

- `Models`: backend request/response DTOs, session values, and feature-specific validation (for example configuration drafts and report export filters).
- `Services/Networking`: one Alamofire `APIService`, feature extensions such as `APIService+Auth`, `APIService+Clearing`, and `APIService+Configuration`, configuration, error decoding, bearer headers, idempotency keys, and cancellation.
- `Services/Security`: Keychain credential persistence.
- `Repositories`: one repository per feature (`AuthRepository`, `OverviewRepository`, `SettlementsRepository`, `SettlementDetailRepository`, `EscrowRepository`, `ReportsRepository`, `StatementsRepository`, `ClearingRepository`, `ReportExportRepository`, `ConfigurationRepository`). Repositories own endpoint orchestration and response validation. Protocols support injected test doubles.
- `ViewModels`: observable, main-actor UI state and actions; no networking in views.
- `Views`: native SwiftUI screens per feature, bottom navigation, account sheet, settings, and shared theme components.
- `App`: dependency composition (`AppContainer`).

Flow: View → ViewModel → Repository → APIService → backend. Passwords are never persisted. Keychain stores only the access token and its expiry, scoped to the configured API environment, with `WhenUnlockedThisDeviceOnly` accessibility.

## Run

The app always talks to a live ExactLedger backend; there is no built-in mock mode. `AppContainer` builds the single `APIService` from `APIConfiguration.current()` and injects it into every repository.

Open `ExactLedger/ExactLedger.xcodeproj` in Xcode 27.2 or later (the existing project uses the new `project.xcproj` format), select the ExactLedger scheme and an iPhone simulator. Deployment target is iOS 18.6. The app uses the existing Alamofire 5.12.2 dependency; only the static package product is linked.

Set the target's `EXACTLEDGER_API_BASE_URL` build setting to your HTTPS API origin. It is injected as `ExactLedgerAPIBaseURL` in the generated Info.plist. The default is `https://localhost:7243`, matching the backend's host launch profile. If the value is missing or not an HTTPS origin, the app shows an "Unable to start" screen instead of sign-in. Localhost refers to the Mac for a simulator; a physical phone needs a reachable HTTPS host instead. The server certificate must be trusted by that device/simulator. TLS verification is not bypassed, and the HTTP-only Docker endpoint is not used for credentials.

Start and seed the backend using [the authentication guide](../../backend/docs/development/authentication.md). Use an externally provisioned username and your local seed password. No credentials are included in the app. Set a signing team and bundle identifier when running on a physical device.

The app calls `POST /v1/auth/login` and then `GET /v1/auth/me`. Only a successfully loaded identity and saved credential unlock the app. On launch, saved sessions are revalidated through `/me`; transient failures show retry/sign-in options without erasing the token. Expiry or an authenticated 401 returns to sign-in. Expiry is checked both by a timer and when the app becomes active. There is no refresh-token endpoint. Sign-out clears local credentials; it cannot revoke an already issued backend token.

Light/dark colors follow Stitch, using native system typography and SF Symbols. The app icon (`Assets.xcassets/AppIcon`) has light, dark, and tinted iOS variants. Loading, invalid credentials, rate limiting, connection errors, and expired-session messages are supported. Preview-only controls from Stitch are omitted.

## Overview and existing API contracts

The Overview follows View → ViewModel → Repository → APIService. The single Alamofire API service has separate `APIService+Auth`, `APIService+Reports`, and `APIService+Settlements` files. `OverviewViewModel` owns UI state; the repository owns endpoint orchestration and DTO-to-summary mapping. All layers remain Xcode groups in the application target.

Only these existing read endpoints supply Overview:

- `GET /v1/reports/account-balances?currency=USD&offset=0&limit=1000`: load every page before summing returned Payable `balance`, `available`, and `reserved` values and Escrow `balance` values. Revenue and Clearing accounts are not added to these cards.
- `GET /v1/reports/payout-instructions?currency=USD&offset=0&limit=1`: read the server's full-report `paid` total. The label is **Confirmed payouts · All time**, not MTD; this report filters by batch business date, not confirmation date.
- `GET /v1/settlements?currency=USD&offset=0&limit=5`: recent full-access or Payee-specific settlement DTOs exactly as returned by the backend.

`MoneyAmount` retains canonical decimal strings and aggregates them with signed integer digits; it never uses floating point, rounds amounts, or imposes Decimal/Int64 limits. This only totals already-calculated backend balances for presentation. Settlement, reservation, and payout business calculations remain on the server. Empty reports produce currency-precision zeros; incomplete pages, duplicate accounts, changed record counts, missing totals, and currency mismatches produce retryable UI errors rather than misleading partial totals. Existing paginated reports are live reads, not a transactionally frozen snapshot.

Finance/Auditor can request global balances; Payee queries are scoped by the server to their identity. Administrator alone does not grant finance access. The mobile permission checks only adapt the UI and skip disallowed requests; backend authorization remains authoritative. Combined-role settlement visibility is separate from balance visibility.

Overview includes loading, error/retry, empty settlements, pull-to-refresh, and currency-change race handling. Recent settlement rows expand to show returned IDs and allocations, with a link to the same settlement detail screen used by the Settlements list. “View all settlements” selects the Settlements tab. No unsupported totals, merchant names, attention counts, or clearing statuses are invented. Overview, Reports, and Statements reload their balances after a clearing batch is prepared or confirmed.

## Settlements and bottom navigation

Finance/Auditor use Overview, Settlements, Escrow, Reports, and More. A Payee-only identity uses Overview, Settlements, Escrow, and Statements. Admin-only and Integrator identities get Overview, Settlements, and More; combined roles use their explicit permissions. Each tab has its own native navigation stack. Tab state is discarded on sign-out/account change.

More contains the account sheet and sign-out, then role-gated entries: Clearing (FinanceOperator or Scheduler), Report exports (any role allowed to export), and Configuration (ConfigurationAdministrator or Auditor), followed by Settings and the signed-in user's roles.

`SettlementsViewModel` owns filtering, search, paging, and errors. `SettlementsRepository` calls the existing `APIService+Settlements` method. Selecting All omits the optional `currency` query; filtered requests send USD, JPY, or KWD. Pagination uses `offset`, `limit=20`, and `hasMore`; no backend changes are required. Duplicate/invalid responses fail instead of silently skipping or duplicating records. A failed next page preserves loaded rows and retries the same offset. Late responses cannot overwrite a newly selected currency.

Search filters **loaded records** by trade reference, settlement UUID, client ID, or currency. The UI states this scope because the endpoint has no server-side search parameter. Load more remains available even when the current search has no matches.

## Settlement detail and trace

Tapping a settlement in the Settlements list, or "Settlement details" in an expanded Overview row, opens its stored detail through `SettlementDetailViewModel` → `SettlementDetailRepository` → `APIService+SettlementDetails`, which calls `GET /v1/settlements/{id}` and, on request, `GET /v1/settlements/{id}/trace`.

The backend returns two distinct payloads, decoded into separate types so restricted responses can never gain full-settlement fields:

- **Full detail** (FinanceOperator, Auditor, ConfigurationAdministrator, or an Integrator whose client ID matches): trade input, allocations grouped by line and party, the stored fee profile, rules, and accounts snapshot used at posting time, the result hash, and a step-by-step calculation trace with rates, numerators/denominators, rounding mode, weights, and remainders.
- **Own detail** (Payee): only the payee's own allocations and their trace steps.

The repository rejects responses whose ID, currency, profile/client/corporate code, currency exponent, or allocation-to-account mapping do not match the requested settlement and the signed-in role. The trace must carry the same result hash and journal entry as the loaded detail. A 404 shows a "not available to your account" message rather than a generic error; 403 shows a permission message and 401 returns to sign-in, and none of them reveal the requested settlement. Loading, error, retry, and empty-trace states are shown for both detail and trace. VoiceOver reads each label with its value, and section titles and trace steps are headings for rotor navigation; text uses system styles so it scales with Dynamic Type. Nothing is recalculated on the device; the screens display stored server results.

## Escrow

The Escrow tab follows View → EscrowViewModel → EscrowRepository → APIService+Escrow. `GET /v1/escrow` returns a bare array, with optional currency and offset/limit pagination. A full page allows another request; an empty final page ends pagination. Status filtering (All, Due, Held, Released, Refunded) applies to loaded holds. Dates display in local time, and amounts retain backend precision.

FinanceOperator/Scheduler permissions enable confirmation for due Held records. `POST /v1/escrow/holds/{id}/release` sends no body and returns the stored full-release receipt. The server remains authoritative for date, beneficiary, and account eligibility. The UI prevents duplicate submissions, updates only after a validated response, preserves the hold on failure, and supports safe retries using the endpoint’s idempotent behavior. Read-only roles cannot release. Release moves escrow to payable; it does not pay out funds.

## Reports

Finance and Auditor users can open Reports from the bottom navigation. This page supports Account Balances and Payout Instructions using the existing `APIService+Reports` methods. It has USD/JPY/KWD selection, full-report totals, record details, pull-to-refresh, and 20-record pagination. Account balances are current; payout instructions cover all time. Date filtering on this page is separate future work; filtered CSV files are available through [Report exports](#report-exports), linked from the Reports page.

`ReportsRepository` validates report kind/currency, pagination, row identities, columns, exact money fields, and full-report totals. `ReportsViewModel` prevents stale selections from replacing current results and preserves loaded rows on pagination errors. Changed counts, columns, totals, or duplicate IDs require refreshing instead of silently mixing pages. Live reports are not frozen snapshots, so changes that leave these metadata unchanged are not detectable. Totals always describe the full report, never just loaded records.

## Statements

Payee navigation includes a working Statements page. The `StatementsViewModel` → `StatementsRepository` → `APIService+Statements` flow calls `GET /v1/payees/{partyId}/statement` with currency and offset/limit. The party comes from the authenticated session; missing bindings show an access explanation. Backend authorization remains authoritative. No backend changes are needed.

The screen shows all-time activity, six full-statement totals, 20-entry pagination, entry details, and refresh/error/empty states. Statement IDs remain strings because journal lines use composite IDs; reservations may have no journal/account IDs. Exact signed amounts are retained. `heldEscrow` is labeled Net escrow movement, not current escrow balance. Dates display locally; rows retain backend statement order. Date-range filters are not part of this page; a toolbar link opens Report exports for a filtered payee statement CSV.

## Clearing

Clearing is available from More to FinanceOperator and Scheduler users. `ClearingViewModel` / `ClearingDetailViewModel` → `ClearingRepository` → `APIService+Clearing` drive the batch lifecycle **Prepared → Exported → Confirmed** using these endpoints:

- `GET /v1/clearing-batches?offset&limit=50` and `GET /v1/clearing-batches/{id}`: list and read batches.
- `POST /v1/clearing-batches` with a business date (UTC `yyyy-MM-dd`) and currency: prepare a batch. `201 Created` is a new cut, `200 OK` returns the existing batch for that date and currency (the app says so instead of reporting a new cut), and `204 No Content` means there is nothing to clear.
- `POST /v1/clearing-batches/{id}/export` then `GET /v1/clearing-batches/{id}/export` (`text/csv`): create and download the payout instruction file.
- `POST /v1/clearing-batches/{id}/simulate-statement`: generate a **synthetic** bank statement CSV.
- `POST /v1/clearing-batches/{id}/confirm-simulated` with that CSV body: confirm the batch against the statement.

Only FinanceOperator can generate the statement and confirm; Scheduler can prepare and export. Every batch is validated before display: instruction IDs and references are unique, amounts are non-negative and in the batch currency, totals add up, and export/confirmation metadata matches the state. Downloaded CSVs are accepted only with a `text/csv` content type, UTF-8 content, and a SHA-256 that matches the advertised hash; the screen shows the hash and offers Share and Save. Confirmation must return the same currency, total, and statement hash that was sent.

Exporting or sharing a CSV does not mark a payout as paid or execute a bank transfer. A failed or uncertain confirmation keeps the exact statement bytes so a retry cannot create a second payment; a pending prepare request is likewise reused on retry. Server rejections such as statement mismatch, conflicting statement, batch not exported, unconfirmed batch already open, or invalid business date are shown with their line-level details. A busy ledger (`503 LEDGER_BUSY`) shows a specific "try again" message and keeps the same command for the retry.

For QA, an exported batch offers a separately labelled **Mismatch demo** after the synthetic statement is generated. Behind its own confirmation, it submits a copy of the statement with one amount changed, so the server's `STATEMENT_MISMATCH` rejection can be shown; the batch is then reloaded to show nothing was paid. The original statement is kept for the real confirmation, and the demo is disabled while a real confirmation result is uncertain. Preparing and confirming refresh Overview, Reports, and Statements. See [the clearing guide](../../backend/docs/development/clearing.md) for backend behavior.

## Report exports

Report exports produce server-generated CSV files through `ReportExportViewModel` → `ReportExportRepository` → `APIService+ReportExports`. The screen is reachable from More, from the Reports page, and from the Statements toolbar. Six kinds are supported: account balances, trial balance, journal register, payee statement, payout instructions, and batch summary.

FinanceOperator and Auditor can export every kind for any party. A Payee with a bound party can export only account balances, payee statement, and payout instructions, always scoped to their own party. Filters are currency, party ID, from/to dates (`yyyy-MM-dd`), batch ID, and cut sequence (journal register and trial balance only); invalid UUIDs, dates, or ranges are rejected before any request.

`POST /v1/reports/{kind}/exports` sends the filter with an `Idempotency-Key`. The key is stored in `UserDefaults` under a hash of the server, user, kind, and filter **before** the request is sent, so retrying after a failure or relaunch reuses the same export instead of creating another; "Start a new report snapshot" deliberately issues a fresh key. The returned metadata (kind, record count, per-currency totals) is validated, then the file is downloaded from the same-origin route `GET /v1/reports/exports/{id}/download`. The server-supplied `downloadUrl` is never followed. The CSV must match the export's SHA-256 before it can be shared or saved.

## Configuration

Configuration is available from More to ConfigurationAdministrator (read and manage) and Auditor (read-only) users. `ConfigurationViewModel` / `ConfigurationEditorViewModel` → `ConfigurationRepository` → `APIService+Configuration` manage two versioned record kinds:

- **Rules** (`/v1/rules`): regional deductions with region, deduction type, rate units, sequence, beneficiary account, and worked examples.
- **Fee profiles** (`/v1/fee-profiles`): commission, processor rate/fixed/floor/cap, escrow rate, hold days, commission and processor accounts, and worked examples.

Loading also reads regions, deduction types, and every page of accounts and participants (`/v1/accounts`, `/v1/parties`, 100 per page) to populate pickers. Administrators can create a draft, edit an unpublished draft, create a replacement version of a published record, validate a draft's worked examples (`POST …/{id}/validate`), and publish it (`POST …/{id}/publish`). Published versions are read-only.

Before saving, the app checks required fields, integer ranges, money precision for the currency, floor ≤ cap, and account IDs. It also checks version intervals: a replacement must be the next version number, start exactly when the previous published version ends, and keep the same currency and identity keys (region and deduction type, or client and corporate code), and no published version may overlap. Publishing always re-validates; the server repeats every check atomically. Administrators can also register a participant (`POST /v1/parties`) with a name and payout eligibility; retries should keep the same ID and content. See [the configuration guide](../../backend/docs/development/knowledge-configuration.md) for backend rules.

## Verification

The root `Package.swift` is only a macOS test harness compiling the same App composition, Models, Services, Repositories, and ViewModels source files. It does not split the app into packages or change its production target.

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --package-path mobile
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project mobile/ExactLedger/ExactLedger.xcodeproj \
  -scheme ExactLedger -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

Tests cover existing HTTP contracts through Alamofire, timestamp formats, auth storage/session behavior, exact signed amounts, multi-page report aggregation, invalid pagination, full-report payout totals, role gating, refresh errors, currency response races, settlement detail and trace validation, the clearing workflow (including mismatches and retries), report export idempotency and hash checks, and configuration save/validate/publish gates. Test doubles live in `Tests/AuthTests/Fixtures` and are never compiled into the app. They use no live credentials or backend. Before release, verify login/logout/relaunch and each feature with your seeded backend, Keychain on a signed device, VoiceOver, and light/dark simulator layouts.

## Holiday Edition

Use the Holiday Edition button at the top of Sign In, or Settings under More after login. Every role can also open Settings from the Overview account sheet, preserving Payee's four-tab navigation. The preference and optional snowfall are stored on-device using SwiftUI AppStorage, survive sign-out/relaunch, and default to the standard edition. An environment palette updates existing views in place without resetting navigation, credentials, filters, or repositories.

Holiday colors come from the Christmas design system in the Stitch project: parchment, evergreen, holly, and gold, with matching dark assets. Native serif headings approximate the reference typography. Santa is a native SwiftUI vector adaptation because the reference image download was unavailable. The Sign In and Overview seasonal cards make no claims about ledger balances or clearing status. Snowfall is decorative, ignores hit testing, is hidden from accessibility, and stops when Reduce Motion is enabled or the app is inactive. Settings controls snowfall independently of the edition. No backend behavior changes are involved.

## UI strings and localization

English user-facing copy is centralized in `ExactLedger/ExactLedger/Resources/Localizable.xcstrings`. Views and model/error presentation use typed `L10n` accessors from `Models/Localization/L10n.swift`; add future copy to the catalog and expose an accessor instead of embedding English in Swift. Formatted messages use positional placeholders so translations can reorder values. Add translations through Xcode's String Catalog editor; English is currently the only supplied language.

API enum values, report column keys, currency codes, asset/SF Symbol names, accessibility identifiers, and test fixture records remain stable code/data values. Known role, account, and event values are mapped to localized display labels without altering their wire values. Unknown backend labels are shown unchanged. Xcode compiles the catalog into the app's localization resources. The SwiftPM test harness copies and reads the same English catalog because standalone SwiftPM does not compile xcstrings resources.
