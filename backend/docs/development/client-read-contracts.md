# Client display and pagination contracts

These additions support Web and Mobile read screens without changing existing list bodies or financial calculations. All routes require authentication. Existing permissions, client bindings and Payee ownership remain authoritative.

## Participant and actor names

Resolve names once per page rather than issuing a request for every row:

```http
GET /v1/parties/names?ids=<uuid>,<uuid>
GET /v1/users/names?ids=<uuid>,<uuid>
```

Both return arrays of `{ "id": "...", "name": "..." }`. Supply 1–100 comma-separated UUIDs. Duplicates are removed; malformed/empty IDs or excessive inputs return 400. Missing and inaccessible IDs are omitted with the same behavior, so the lookup does not reveal whether an inaccessible participant exists.

Participant names are available to Finance, Configuration Administrator and Auditor. An Integrator can resolve participants appearing in allocations of its own client's settlements; a Payee can resolve only its own bound party. Combined roles grant the union of those scopes. No general participant administration permission is added.

Use participant names for escrow rows, payout instructions and settlement splits. Keep the stable party ID for identity/navigation; a display name is not an accounting identifier or historical snapshot.

Usernames are available only to Finance, Configuration Administrator and Auditor, for `publishedBy` and audit `actorId` display. No passwords, hashes, role assignments or identity administration are exposed. Service actors such as `system` are not UUIDs and should retain their existing readable service ID.

## Escrow filters and metadata

```http
GET /v1/escrow?currency=USD&state=due&offset=0&limit=20
GET /v1/escrow/counts?currency=USD
```

Both routes accept the optional `settlementId` and `currency` filters. List pagination remains offset-based with a maximum page size of 100. The list body remains an array, with additive `tradeId` and nullable `releasedAtUtc` fields on each hold. Single-hold and settlement-specific hold reads expose these fields too. The release timestamp comes from the stored release transition; it is null for unreleased/refunded holds and is never inferred from the due date.

The case-insensitive `state` filter supports:

| Filter | Meaning |
| --- | --- |
| omitted | All visible holds |
| `held` | All untransitioned holds, including due holds |
| `due` | Held with `dueAtUtc` at or before the server's current UTC time |
| `released` | Effective state Released |
| `refunded` | Effective state Refunded |

Due is a subset of Held, not a new stored state. The count route returns `{ "total": 0, "held": 0, "due": 0, "released": 0, "refunded": 0 }` across the full visible, currency/settlement-filtered dataset. It does not depend on loaded pages. `total = held + released + refunded`; do not add Due again. Payee counts are limited to its own party, including when a caller supplies unrelated query parameters.

The escrow list also returns `X-Total-Count` for its selected state and other filters. Use server filtering/counts instead of downloading a fixed maximum number of holds and calculating totals in the browser.

## Paged totals

| Endpoint | Total count |
| --- | --- |
| `GET /v1/settlements` | Additive `totalCount` in the existing page object, and `X-Total-Count` |
| `GET /v1/clearing-batches` | `X-Total-Count`; body remains an array |
| `GET /v1/parties` | `X-Total-Count`; body remains an array and remains Admin/Auditor-only |
| `GET /v1/escrow` | `X-Total-Count`; body remains an array |

Totals cover the complete authorized/filtered dataset, even when the requested offset yields an empty page. These are live reads; concurrent operations can change rows and totals between requests. Existing clients can ignore the new fields/headers. A Web client using a different origin needs its deployment's CORS policy to expose `X-Total-Count`, or can use a same-origin API proxy; this change does not introduce a permissive CORS policy.

## Account register report and CSV

```http
GET /v1/reports/account-register?currency=USD&from=2026-12-01&to=2026-12-31
POST /v1/reports/account-register/exports
Idempotency-Key: <stable-command-key>
Content-Type: application/json

{"currency":"USD","from":"2026-12-01","to":"2026-12-31"}
```

Finance/Auditor can read/export this report. It uses the same inclusive UTC dates, account types, normal sides and exact opening/activity/closing balances as `GET /v1/ledger/accounts`. Party, batch and sequence-cut filters are not supported for this report and return 400 instead of being silently ignored. Full-report totals aggregate debit and credit activity by currency.

The export returns the existing frozen artifact metadata and authenticated download URL. Retry with the same key and filter to get the original artifact, timestamp, SHA-256 and bytes. A changed filter with the same key returns 409. CSV rows are ordered by account ID and preserve exact decimal strings.

Apply migration `20261213000000_AccountRegisterExports` before enabling this report. It extends the allowed artifact-kind constraint without changing existing exports or runtime privileges. A downgrade to the old constraint refuses to proceed if account-register artifacts already exist; it does not delete immutable artifacts.
