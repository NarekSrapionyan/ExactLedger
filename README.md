# ExactLedger

**Micro-billing and multi-party fee settlement with exact monetary arithmetic and double-entry accounting.**

ExactLedger models how a marketplace distributes a captured payment between sellers, affiliates, fee recipients, and escrow accounts. It applies versioned regional deductions and corporate fee policies, records balanced journal entries, and groups payable amounts into daily clearing batches.

The project combines a C# backend, a React Web client, and a SwiftUI iOS client in one repository. It is an educational financial accounting MVP: bank statements and confirmation are simulated; no real money is transferred.

## Core capabilities

- **Exact payment splits.** Integer minor units and deterministic allocation rules preserve every cent across USD, JPY, and KWD. API money amounts use decimal strings.
- **Double-entry ledger.** Each posted journal balances. Database constraints and immutable posting history protect accounting records.
- **Versioned financial policies.** Regional deductions, corporate commissions, processor fees, floors/caps, and escrow settings are validated against expected-result fixtures before publication. Settlements retain the configuration used at posting time.
- **Escrow and refunds.** Due escrow releases and eligible full refunds follow explicit accounting rules and safe retry behavior.
- **Daily clearing.** Scheduled or manually triggered cuts freeze payout instructions per currency. CSV export and simulated bank reconciliation distinguish reserved funds from confirmed payouts.
- **Traceable financial records.** Settlement calculation traces, balances, statements, journal reports, and immutable CSV exports support verification. Export metadata includes record counts, totals, and SHA-256 checksums.
- **Controlled access.** Authenticated API operations enforce Finance, Configuration Administrator, Payee, Auditor, Integrator, and Scheduler permissions, including own-party access and transactional audit records.

## Architecture

The backend owns all financial calculations, authorization, transactions, and persistence. Clients consume its REST API and display exact server-provided monetary values.

```text
SwiftUI iOS client       React Web client
         \                 /
          Authenticated REST API
                    |
          Application use cases
                    |
       Domain rules and exact arithmetic
                    |
     Infrastructure / PostgreSQL ledger
```

Within the backend, Domain contains the financial model, Application coordinates use cases through explicit ports, Infrastructure implements persistence and external adapters, and API exposes authenticated endpoints. Clearing and escrow workers execute backend operations through the same accounting rules.

## Technology stack

| Area               | Technologies                                                                                                                                                     |
| ------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Backend            | C# 14, .NET 10, ASP.NET Core, REST, OpenAPI, JWT authentication                                                                                                  |
| Persistence        | PostgreSQL 17, Entity Framework Core, Npgsql, database migrations and ledger constraints                                                                         |
| Mobile             | Swift, SwiftUI, Alamofire, Keychain, Swift Testing, Xcode                                                                                                        |
| Web                | React 18, TypeScript (strict), Vite, Tailwind CSS, React Router, TanStack Query, OpenAPI-generated client (Orval), React Hook Form and Zod                       |
| Testing            | xUnit, ASP.NET Core integration tests, Testcontainers for PostgreSQL, Roslyn architecture checks, Coverlet; Vitest and React Testing Library for Web, Playwright |
| Development and CI | Docker Compose, GitHub Actions, locked NuGet and npm dependencies, pinned .NET SDK, Node.js 22                                                                   |

## Repository structure

```text
ExactLedger/
├── backend/
│   ├── src/                # Domain, Application, Infrastructure, API
│   ├── tests/              # Domain, architecture, integration tests
│   ├── docs/               # Architecture decisions, contracts, runbooks
│   ├── scripts/            # Coverage, environment and delivery checks
│   └── compose.yaml        # PostgreSQL, migrations, identity seed, API
├── frontend/               # React Web client: source, tests, docs, design references
├── mobile/                 # iOS workspace; application delivered in PR #34
├── .github/workflows/      # Backend and Web CI workflows
└── README.md
```

Each application keeps its source, dependencies, tests, and application-specific configuration in its own directory. See the [Backend](backend/README.md), [Mobile](mobile/README.md), and [Web](frontend/README.md) guides.

## Getting started

### Backend

Install the .NET SDK pinned in `backend/global.json`. Docker with Compose is needed for the documented PostgreSQL environment and database integration tests.

Run .NET and Compose commands from `backend/`:

```sh
cd backend
dotnet restore ExactLedger.sln --locked-mode
dotnet build ExactLedger.sln --configuration Release --no-restore
dotnet test ExactLedger.sln --configuration Release --no-build --filter "Category!=PostgreSQL"
```

Follow the [local database and API setup](backend/docs/development/local-docker.md) to configure and start the application. Copy `backend/.env.example` to `backend/.env` and set local values as described in that guide. Credentials and tokens must stay outside source control.

The [authentication guide](backend/docs/development/authentication.md) explains provisioned test identities and API access. Account self-registration is outside the current MVP scope.

### Mobile

The SwiftUI application is delivered separately in [PR #34](https://github.com/NarekSrapionyan/ExactLedger/pull/34), with all application code and tests under `mobile/`. Building iOS requires macOS and Xcode. Its setup guide covers the HTTPS API address, provisioned accounts, simulator/device networking, and test commands.

### Web

The React Web client covers every role: Finance operators, Auditors, Configuration Administrators, Integrators, Payees and the Scheduler. It needs Node.js 22.13 or later and a running API; by default it uses the Compose API on `http://localhost:8080`:

```sh
cd frontend
npm ci
cp .env.example .env.local   # PowerShell: Copy-Item .env.example .env.local
npm run dev
```

Open <http://localhost:5173> and sign in with a provisioned account. The [Web guide](frontend/README.md) covers configuration, production hosting and the page map; the [user guide](frontend/docs/user-guide.md) explains each role's workflows.

## Verification

Backend CI restores locked dependencies, builds with warnings as errors, runs tests on Linux and Windows, enforces Domain coverage, and checks the Docker Compose environment. Linux includes PostgreSQL integration tests; Windows runs the tests that do not require Linux containers.

Web CI installs locked npm dependencies, checks that the generated API client matches the committed OpenAPI document, then lints, tests and builds the client. The Mobile PR adds a separate workflow for Swift tests and Debug/Release iOS Simulator builds. Automated checks complement the live Finance/Admin/Payee acceptance journeys and UI/accessibility QA.

## Documentation

- [Architecture decisions](backend/docs/architecture/)
- [Database and persistence](backend/docs/development/database.md)
- [Financial configuration](backend/docs/development/knowledge-configuration.md)
- [Settlements and calculation traces](backend/docs/development/settlements.md)
- [Clearing and simulated reconciliation](backend/docs/development/clearing.md)
- [Reports and CSV exports](backend/docs/development/reports.md)
- [Backend delivery runbook](backend/docs/development/delivery-runbook.md)
- [Automation and PRP routes](backend/docs/development/automation-and-contracts.md)
- [Web client guide](frontend/README.md) and [user guide](frontend/docs/user-guide.md)

## Project scope

The backend implements the educational settlement MVP, and the React Web client covers its workflows for every role. Mobile integration is under review. Production bank/PSP connectivity, foreign exchange, partial refunds, chargebacks, and production availability guarantees are outside the current scope.
