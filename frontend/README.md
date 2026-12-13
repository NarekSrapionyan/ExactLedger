# ExactLedger web

React web frontend for the ExactLedger settlement API (`../backend`). It covers every screen in
`docs/design/exactledger-web-design` for each role: finance operators, auditors, configuration
administrators, integrators, schedulers and payees. It also has the pages the designs list as
not designed yet, plus detail pages for every record the API exposes (see [Pages](#pages)).

All money is calculated by the backend. The browser only displays the exact decimal strings the
API returns and never converts an amount to a JavaScript number (PRP C-02, C-07).

- How to use the app, by role: [`docs/user-guide.md`](docs/user-guide.md)
- Implementation status and API gaps: [`docs/plan.md`](docs/plan.md)
- Designs the screens follow: [`docs/design/exactledger-web-design`](docs/design/exactledger-web-design/README.md)

## Stack

React 18, TypeScript (strict), Vite 8, Tailwind CSS 3 with the design tokens, React Router 7,
TanStack Query 5, an Orval-generated API client (axios), React Hook Form with Zod, and Vitest with
React Testing Library.

## Run it

### Quick start after initial setup

Start Docker Desktop. In one terminal, run from the repository root:

```sh
cd backend
docker compose --profile app up --build -d
```

In a second terminal:

```sh
cd frontend
npm run dev
```

Open the Web app at <http://localhost:5173> and Swagger UI at <http://localhost:8080/swagger>.
The containers run in the background; keep the frontend terminal open and press Ctrl+C to stop it.
If dependencies are missing, run `npm ci` once in `frontend/` before starting it.
Sign in with a provisioned username such as `finance` or `demo-admin` and the `SEED_PASSWORD`
from `backend/.env`. The API's Swagger UI is served only in Development.

### Initial setup

You need Node.js 22.13 or later and a running ExactLedger API.

**1. Start the API.** From `../backend`, follow the
[local Docker setup](../backend/docs/development/local-docker.md): copy `.env.example` to `.env`,
choose the passwords, `SEED_PASSWORD` and JWT signing key, then run
`docker compose --profile app up --build -d`. The API listens on `http://localhost:8080`.

By default the API releases due escrow holds every minute and prepares each currency's clearing
batch at 00:05 UTC. For a demo where you do this by hand in the app, set
`ESCROW_SCHEDULE_ENABLED=false` and `CLEARING_SCHEDULE_ENABLED=false` in `../backend/.env` before
starting it.

**2. Start the web app.**

```sh
cd frontend
npm ci
cp .env.example .env.local   # PowerShell: Copy-Item .env.example .env.local
npm run dev                  # http://localhost:5173
```

The dev server forwards `/api/*` to `VITE_API_PROXY_TARGET` (default `http://localhost:8080`), so
the browser makes same-origin requests. The backend has no CORS policy, so it must be called this
way. A `502` from `/api` means the dev server cannot reach that URL: check that the API is running
and that the port and scheme (`http` or `https`) match.

If you run the API on the host instead (`dotnet run --project src/el.Api`, see
[Database in Docker, API on the host](../backend/docs/development/local-docker.md#database-in-docker-api-on-the-host)),
set `VITE_API_PROXY_TARGET=https://localhost:7243` in `.env.local`.

### Data for a demo

A new database holds the synthetic seed only: parties, accounts, regions and published example
fee profiles. Create activity in the app (register participants, publish a fee profile, submit
trades as an integrator, release escrow, run a clearing batch), or run the
[repeatable Finance and Payee journey](../backend/docs/development/delivery-runbook.md#repeatable-finance-and-payee-journey)
from the backend runbook against a fresh database.

### Signing in

The backend seeds these identities. Their password is the `SEED_PASSWORD` from `../backend/.env`.

| Username | Home page and access |
|---|---|
| `finance` | Overview; settlements, escrow (release), clearing (prepare, export, simulated confirmation), reports, ledger accounts, audit |
| `auditor` | Overview; settlements and traces, escrow, reports, ledger accounts, administration (read-only), audit |
| `admin` | Workspace home; settlements, administration (participants, fee profiles, regional rules, taxonomy), audit |
| `demo-admin` | Union of administrator and finance operator |
| `integrator`, `integrator-other` | Workspace home; own client's settlements, new settlement, full refund |
| `scheduler` | Workspace home; clearing (prepare and export), release of due escrow holds |
| `payee-seller-1`, `payee-seller-2` | Payee overview; own allocations, escrow holds and statements |

Every identity also has **Your account** (roles, bindings, permissions, session, theme) and **Help**.

## Pages

| Route | Page | Who |
|---|---|---|
| `/login` | Sign in | everyone |
| `/` | Operator overview, payee overview, or workspace home (by role) | everyone |
| `/settlements`, `/settlements/new` | Settlement list (open by ID), new settlement | readers; integrators submit |
| `/settlements/:id`, `/settlements/:id/trace` | Settlement detail; full calculation trace | readers (payees see their own lines) |
| `/escrow`, `/escrow/holds/:id` | Escrow holds by status with counts, opening on the due ones for finance (open by ID); one hold with its lifecycle and release | finance, auditor, payee (own holds) |
| `/clearing`, `/clearing/:batchId` | Clearing batches; one batch (export, confirm) | finance, scheduler |
| `/reports`, `/statements` | Financial reports and CSV exports, the account register (opening and closing balances for a period); payee statements | finance, auditor, payee |
| `/ledger/accounts/:id` | One ledger account: debits, credits, balance, reserved and available | finance, auditor |
| `/admin` | Participants, fee profiles, regional rules, regions and deduction types | admin, auditor (read-only) |
| `/admin/participants/:id` | One participant: status, payout eligibility, accounts, report links | admin, auditor |
| `/admin/profiles/:id/view`, `/admin/rules/:id/view` | One configuration version: terms, examples, version history | admin, auditor |
| `/admin/profiles/new`, `/admin/profiles/:id`, `/admin/rules/...` | Configuration editors (drafts) | admin |
| `/audit` | Audit history, with links to the audited records | finance, admin, auditor |
| `/account`, `/help` | Your account; help with role guides and a glossary | everyone |

## Scripts

| Command | What it does |
|---|---|
| `npm run dev` | Dev server with the API proxy |
| `npm run build` | Typecheck and production build into `dist/` |
| `npm run lint` | ESLint (type-aware), including the money rules |
| `npm run test` | Vitest unit and component tests |
| `npm run api:export -- <api url>` | Saves the API's OpenAPI document to `docs/openapi.json` (API must run in Development) |
| `npm run api:gen` | Regenerates `src/api/generated` from `docs/openapi.json` (never edit generated files) |

`.npmrc` sets `legacy-peer-deps`, because npm 11 crashes while resolving Vite 8's optional
WebAssembly peers. Every peer this project needs is listed in `package.json`.

## Continuous integration

[`.github/workflows/frontend-ci.yml`](../.github/workflows/frontend-ci.yml) runs on pushes and pull
requests to `development` and `main` that change `frontend/`. It installs the locked dependencies
with `npm ci`, fails if `src/api/generated` does not match `docs/openapi.json`, then runs
`npm run lint`, `npm run test` and `npm run build`. After an API change, run `npm run api:export`
against the updated API and `npm run api:gen`, and commit both.

## Production

`npm run build` produces static files in `dist/`. Serve them behind the same origin as the API.
For example, a reverse proxy serves `/` from `dist/` and forwards `/api/*` to the API with the
`/api` prefix removed. Build with `VITE_API_BASE_URL` set if the path differs. Requirements:

- **HTTPS only.** Outside Development the API rejects plain HTTP with `HTTPS_REQUIRED`.
- **SPA fallback.** Unknown paths must return `index.html`, so routes such as
  `/settlements/<id>` work on reload.
- **Same origin.** Calling the API from another origin fails, because the backend adds no CORS headers.

## Structure

```text
src/
  api/          axios instance (http.ts), errors, typed wrappers for undocumented responses, generated/
  components/   ui/ design-system components, shell/ (sidebar, page header, tab bar), form/ fields,
                QueryView (loading/empty/error), FindById, KpiCard
  features/     auth, account, help, overview (operator, payee, workspace home), settlements
                (list, detail, trace, new), escrow (list, hold detail), clearing, reports (and account register), ledger
                (account balance), admin (participants, profiles, rules, taxonomy, version views), audit
  routes/       router (lazy-loaded pages), guards (auth, role permissions, home by role)
  lib/          money and date formatting, roles, session, ids, CSV, theme
```

Roles drive both navigation and page access (`src/lib/roles.ts` mirrors the backend permission
matrix). The API still enforces every permission. Gaps between the designs and the API are
listed in `docs/plan.md`.
