# ExactLedger Mobile

The native SwiftUI client implements authentication, Overview, Settlements, and role-aware bottom navigation using the existing ExactLedger REST API. Successful authentication opens the Overview tab; account details and sign-out are available from Overview and More. This implementation changes only mobile code and requires no new backend endpoints.

## Structure

The app uses folders/Xcode groups in a single application target, not separate layer packages:

- `Models`: backend request/response DTOs and session values.
- `Services/Networking`: one Alamofire `APIService`, feature extensions such as `APIService+Auth`, configuration, error decoding, bearer headers, and cancellation.
- `Services/Security`: Keychain credential persistence.
- `Repositories`: `AuthRepository` handles authentication; `OverviewRepository` assembles display summaries; `SettlementsRepository` loads and validates settlement pages. Protocols support injected test doubles.
- `ViewModels`: observable, main-actor UI state and actions; no networking in views.
- `Views`: native SwiftUI sign-in, Overview, Settlements, record summary, bottom navigation, account sheet, and shared theme components.
- `App`: dependency composition.

Flow: View → ViewModel → Repository → APIService → backend. Passwords are never persisted. Keychain stores only the access token and its expiry, scoped to the configured API environment, with `WhenUnlockedThisDeviceOnly` accessibility.

## Run

**The app currently defaults to mock mode. No backend, API configuration, certificate, or Keychain setup is needed.** Run the ExactLedger scheme and tap Sign in with the prefilled `finance` / `demo` credentials. A mock-data label stays visible. Sign out to switch demo accounts; all use the password `demo`:

| Username | Roles |
| --- | --- |
| `finance` | FinanceOperator |
| `payee` | Payee (own balances and allocations) |
| `auditor` | Auditor |
| `admin` | ConfigurationAdministrator (no finance access) |
| `integrator` | Integrator |
| `demo-admin` | ConfigurationAdministrator + FinanceOperator |

An incorrect username/password exercises the invalid-credentials state. Mock sessions are held in memory; restarting the app returns to sign-in. Requests have a short local delay to exercise loading states. There are 42 stable settlement records across three currencies (14 each); Overview shows five for its selected currency, and Settlements loads 20 per page.

`AppContainer` is the composition switch. Its default `.mock` injects `MockAPIService` and `MockCredentialStore` into the **same production repositories and view models**, so DTO mapping, pagination, totals, and UI state still follow the real architecture. No Alamofire session or real Keychain store is created in mock mode. API services and feature extensions remain implemented for live use.

For other local scenarios, use `AppContainer(mockScenario: .empty)` or `AppContainer(mockScenario: .overviewErrorOnce)` in `MyApp`. The latter fails the first Overview load and succeeds on retry. `MockAPIService` also accepts a shorter `lifetime` for session-expiry testing.

`.settlementsErrorOnce` fails the first settlement request (including Overview's recent request); `.settlementsPageErrorOnce` fails the first request with an offset greater than zero, allowing the Settlements load-more retry flow to be tested. Existing rows stay visible on a next-page failure.

When backend testing is wanted later, explicitly change the composition to `AppContainer(dataSource: .live)`. The following API/signing setup applies to **live mode** only.

Open `ExactLedger/ExactLedger.xcodeproj` in Xcode 27.2 or later (the existing project uses the new `project.xcproj` format), select the ExactLedger scheme and an iPhone simulator. Deployment target is iOS 18.6. The app uses the existing Alamofire 5.12.2 dependency; only the static package product is linked.

Set the target's `EXACTLEDGER_API_BASE_URL` build setting to your HTTPS API origin. It is injected as `ExactLedgerAPIBaseURL` in the generated Info.plist. The default is `https://localhost:7243`, matching the backend's host launch profile. Localhost refers to the Mac for a simulator; a physical phone needs a reachable HTTPS host instead. The server certificate must be trusted by that device/simulator. TLS verification is not bypassed, and the HTTP-only Docker endpoint is not used for credentials.

Start and seed the backend using [the authentication guide](../../docs/development/authentication.md). Use an externally provisioned username and your local seed password. No credentials are included in the app. Set a signing team and bundle identifier when running on a physical device.

The app calls `POST /v1/auth/login` and then `GET /v1/auth/me`. Only a successfully loaded identity and saved credential unlock the app. On launch, saved sessions are revalidated through `/me`; transient failures show retry/sign-in options without erasing the token. Expiry or an authenticated 401 returns to sign-in. Expiry is checked both by a timer and when the app becomes active. There is no refresh-token endpoint. Sign-out clears local credentials; it cannot revoke an already issued backend token.

Light/dark colors follow Stitch, using native system typography and SF Symbols. Loading, invalid credentials, rate limiting, connection errors, and expired-session messages are supported. Preview-only controls from Stitch are omitted. `AuthPreviews.swift` includes light, dark, expired-session, and accessibility-size previews without network calls.

## Overview and existing API contracts

The Overview follows View → ViewModel → Repository → APIService. The single Alamofire API service has separate `APIService+Auth`, `APIService+Reports`, and `APIService+Settlements` files. `OverviewViewModel` owns UI state; the repository owns endpoint orchestration and DTO-to-summary mapping. All layers remain Xcode groups in the application target.

Only these existing read endpoints supply Overview:

- `GET /v1/reports/account-balances?currency=USD&offset=0&limit=1000`: load every page before summing returned Payable `balance`, `available`, and `reserved` values and Escrow `balance` values. Revenue and Clearing accounts are not added to these cards.
- `GET /v1/reports/payout-instructions?currency=USD&offset=0&limit=1`: read the server's full-report `paid` total. The label is **Confirmed payouts · All time**, not MTD; this report filters by batch business date, not confirmation date.
- `GET /v1/settlements?currency=USD&offset=0&limit=5`: recent full-access or Payee-specific settlement DTOs exactly as returned by the backend.

`MoneyAmount` retains canonical decimal strings and aggregates them with signed integer digits; it never uses floating point, rounds amounts, or imposes Decimal/Int64 limits. This only totals already-calculated backend balances for presentation. Settlement, reservation, and payout business calculations remain on the server. Empty reports produce currency-precision zeros; incomplete pages, duplicate accounts, changed record counts, missing totals, and currency mismatches produce retryable UI errors rather than misleading partial totals. Existing paginated reports are live reads, not a transactionally frozen snapshot.

Finance/Auditor can request global balances; Payee queries are scoped by the server to their identity. Administrator alone does not grant finance access. The mobile permission checks only adapt the UI and skip disallowed requests; backend authorization remains authoritative. Combined-role settlement visibility is separate from balance visibility.

Overview includes loading, error/retry, empty settlements, pull-to-refresh, and currency-change race handling. Recent settlement rows expand to show returned IDs and allocations. “View all settlements” selects the Settlements tab. No unsupported totals, merchant names, attention counts, or clearing statuses are invented. Preview fixtures cover Finance, Payee/dark, empty, error, and accessibility sizes and make no API calls.

## Settlements and bottom navigation

Finance/Auditor use Overview, Settlements, Escrow, Reports, and More. A Payee-only identity uses Overview, Settlements, Escrow, and Statements. Admin-only and Integrator identities get Overview, Settlements, and More; combined roles use their explicit permissions. Each tab has its own native navigation stack. Tab state is discarded on sign-out/account change. More currently contains working account and sign-out actions. Statements is available for Payee users.

`SettlementsViewModel` owns filtering, search, paging, and errors. `SettlementsRepository` calls the existing `APIService+Settlements` method. Selecting All omits the optional `currency` query; filtered requests send USD, JPY, or KWD. Pagination uses `offset`, `limit=20`, and `hasMore`; no backend changes are required. Duplicate/invalid responses fail instead of silently skipping or duplicating records. A failed next page preserves loaded rows and retries the same offset. Late responses cannot overwrite a newly selected currency.

Search filters **loaded records** by trade reference, settlement UUID, client ID, or currency. The UI states this scope because the endpoint has no server-side search parameter. Load more remains available even when the current search has no matches. Tap a row for a summary using the authorized list fields, with exact amounts and selectable IDs. Payees see only their returned allocations. The full calculation/configuration/refund detail screen is separate future work; the summary does not fabricate these fields or call an unimplemented detail API.

## Escrow

The Escrow tab follows View → EscrowViewModel → EscrowRepository → APIService+Escrow. `GET /v1/escrow` returns a bare array, with optional currency and offset/limit pagination. A full page allows another request; an empty final page ends pagination. Status filtering (All, Due, Held, Released, Refunded) applies to loaded holds. Dates display in local time, and amounts retain backend precision.

FinanceOperator/Scheduler permissions enable confirmation for due Held records. `POST /v1/escrow/holds/{id}/release` sends no body and returns the stored full-release receipt. The server remains authoritative for date, beneficiary, and account eligibility. The UI prevents duplicate submissions, updates only after a validated response, preserves the hold on failure, and supports safe retries using the endpoint’s idempotent behavior. Read-only roles cannot release. Release moves escrow to payable; it does not pay out funds.

Mock mode includes 24 holds (12 for Payee), all three currencies, and due/future/released/refunded examples. Successful releases persist for the app container lifetime, return the same receipt on retry, and update mock account balances when Overview refreshes. `.escrowErrorOnce` and `.escrowReleaseErrorOnce` exercise list and confirmation retries. Restarting resets mock activity. No backend files are changed.

## Reports

Finance and Auditor users can open Reports from the bottom navigation. This page currently supports Account Balances and Payout Instructions using the existing `APIService+Reports` methods. It has USD/JPY/KWD selection, full-report totals, record details, pull-to-refresh, and 20-record pagination. Account balances are current; payout instructions cover all time. Date filtering, other report kinds, and persisted CSV exports are separate future work.

`ReportsRepository` validates report kind/currency, pagination, row identities, columns, exact money fields, and full-report totals. `ReportsViewModel` prevents stale selections from replacing current results and preserves loaded rows on pagination errors. Changed counts, columns, totals, or duplicate IDs require refreshing instead of silently mixing pages. Live reports are not frozen snapshots, so changes that leave these metadata unchanged are not detectable. Totals always describe the full report, never just loaded records.

The same mock API supplies Overview and Reports, including the balance effects of mock escrow releases. `.empty` exercises empty reports; `.reportsErrorOnce` fails the first report request (including Overview if opened first). Light/dark, empty, error, and accessibility-size previews are included. Production layers remain Xcode groups with no backend changes.

## Statements

Payee navigation now includes a working Statements page. The `StatementsViewModel` → `StatementsRepository` → `APIService+Statements` flow calls `GET /v1/payees/{partyId}/statement` with currency and offset/limit. The party comes from the authenticated session; missing bindings show an access explanation. Backend authorization remains authoritative. No backend changes are needed.

The screen shows all-time activity, six full-statement totals, 20-entry pagination, entry details, and refresh/error/empty states. Statement IDs remain strings because journal lines use composite IDs; reservations may have no journal/account IDs. Exact signed amounts are retained. `heldEscrow` is labeled Net escrow movement, not current escrow balance. Dates display locally; rows retain backend statement order. Date-range filters and CSV export are not part of this page yet.

Mock statements contain 24 illustrative entries per currency, scoped to the signed-in payee, plus two journal lines for each matching mock escrow release. This illustrative history is independent of the Overview opening balance fixtures; it is not a reconciliation of those balances. `.statementsErrorOnce` supports retry testing and `.empty` supports empty states. Sign in as `payee` / `demo` to see the tab.

## Verification

The root `Package.swift` is only a macOS test harness compiling the same App composition, Models, Services, Repositories, and ViewModels source files. It does not split the app into packages or change its production target.

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --package-path mobile
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project mobile/ExactLedger/ExactLedger.xcodeproj \
  -scheme ExactLedger -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

Tests cover existing HTTP contracts through Alamofire, timestamp formats, auth storage/session behavior, exact signed amounts, multi-page report aggregation, invalid pagination, full-report payout totals, role gating, refresh errors, and currency response races. They use no live credentials or backend. Before release, verify login/logout/relaunch and Overview with your seeded backend, Keychain on a signed device, VoiceOver, and light/dark simulator layouts.

## Holiday Edition

Use the Holiday Edition button at the top of Sign In, or Settings under More after login. Every role can also open Settings from the Overview account sheet, preserving Payee's four-tab navigation. The preference and optional snowfall are stored on-device using SwiftUI AppStorage, survive sign-out/relaunch, and default to the standard edition. An environment palette updates existing views in place without resetting navigation, credentials, filters, or repositories.

Holiday colors come from the Christmas design system in the Stitch project: parchment, evergreen, holly, and gold, with matching dark assets. Native serif headings approximate the reference typography. Santa is a native SwiftUI vector adaptation because the reference image download was unavailable. The Sign In and Overview seasonal cards make no claims about ledger balances or clearing status. Snowfall is decorative, ignores hit testing, is hidden from accessibility, and stops when Reduce Motion is enabled or the app is inactive. Settings controls snowfall independently of the edition. No backend or mock-data behavior changes are involved.

## UI strings and localization

English user-facing copy is centralized in `ExactLedger/ExactLedger/Resources/Localizable.xcstrings`. Views and model/error presentation use typed `L10n` accessors from `Models/Localization/L10n.swift`; add future copy to the catalog and expose an accessor instead of embedding English in Swift. Formatted messages use positional placeholders so translations can reorder values. Add translations through Xcode's String Catalog editor; English is currently the only supplied language.

API enum values, report column keys, currency codes, asset/SF Symbol names, accessibility identifiers, preview names, and mock records remain stable code/data values. Known role, account, and event values are mapped to localized display labels without altering their wire values. Unknown backend labels are shown unchanged. Xcode compiles the catalog into the app's localization resources. The SwiftPM test harness copies and reads the same English catalog because standalone SwiftPM does not compile xcstrings resources.
