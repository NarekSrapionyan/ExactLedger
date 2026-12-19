# ExactLedger

Marketplace billing and multi-party settlement with exact money calculations and double-entry accounting.

ExactLedger splits payments between sellers, affiliates and fee recipients, applies versioned regional deductions and fee policies, manages escrow and refunds, and prepares daily payout batches. Web and iOS use the same authenticated REST API.

This is an educational financial accounting MVP. Bank statements and payment confirmation are simulated; the application does not transfer real money.

## Core capabilities

| Area | Capabilities |
| --- | --- |
| Payment distribution | Deterministic splits between sellers, affiliates and fee recipients, with exact rounding and allocation |
| Financial policies | Versioned regional deductions, corporate fees, processor charges and escrow terms |
| Accounting | Balanced double-entry journals, immutable posted history and separate currency ledgers |
| Escrow and refunds | Held funds, due releases and eligible full refunds with safe retries |
| Clearing | Daily or manual payout batches, CSV exports and simulated bank reconciliation |
| Reporting | Balances, statements, journal and account registers, settlement traces and audit history |
| Access control | JWT authentication with role, client and participant permissions |

## Architecture

The backend is the source of truth for financial calculations, authorization and accounting records. Web and iOS consume the same REST API and present results according to the signed-in user's permissions.

```mermaid
flowchart TD
    Web[React Web] --> API[ASP.NET Core REST API]
    Mobile[SwiftUI iOS] --> API
    API --> Application[Application use cases]
    Workers[Clearing and escrow workers] --> Application
    Application --> Domain[Domain rules and exact arithmetic]
    Application --> Ports[Persistence and integration ports]
    Infrastructure[Infrastructure adapters] -. implement .-> Ports
    Infrastructure --> Database[(PostgreSQL)]
```

The backend follows a layered architecture:

- **Domain** defines money, allocation, settlement and ledger rules.
- **Application** coordinates use cases and defines interfaces for persistence and integrations.
- **Infrastructure** implements database access, authentication support and external adapters.
- **API** exposes authenticated HTTP endpoints and composes the application.

Clearing and escrow workers use the same application operations as manually triggered workflows. The clients keep settlement business calculations on the server.

## Financial integrity

Money is stored as integer minor units and exchanged as decimal strings in API requests and responses. USD, JPY and KWD have separate ledgers and retain their respective precision.

Posted journals must balance. Database permissions and constraints protect finalized accounting history, while settlements retain the configuration used at posting time. Calculation traces, audit records and checksummed CSV exports support verification and reconciliation.

## Technology stack

| Area | Technologies |
| --- | --- |
| Backend | C# 14, .NET 10, ASP.NET Core, REST, OpenAPI and Swagger UI |
| Persistence | PostgreSQL 17, Entity Framework Core, Npgsql and schema migrations |
| Web | React 18, TypeScript, Vite, Tailwind CSS, React Router and TanStack Query |
| Web API integration | OpenAPI-generated client, Axios, React Hook Form and Zod |
| Mobile | Swift, SwiftUI, Alamofire and Keychain |
| Authentication | JWT bearer tokens and role-based authorization |
| Testing | xUnit, Testcontainers, architecture checks, Vitest, React Testing Library and Swift Testing |
| Delivery | Docker Compose and GitHub Actions |

## Repository structure

```text
ExactLedger/
├── backend/       API, domain logic, persistence, tests and backend documentation
├── frontend/      React application, tests and Web documentation
├── mobile/        SwiftUI application, tests and iOS documentation
├── .github/       CI workflows and repository configuration
└── README.md      Project overview
```

## Application guides

Setup, configuration, startup, shutdown and test commands are documented separately for each application:

| Guide | Contents |
| --- | --- |
| [Backend](backend/README.md) | Docker environment, API and Swagger, database, demo accounts and .NET tests |
| [Frontend](frontend/README.md) | Web setup, API connection, development commands and deployment |
| [Mobile](mobile/README.md) | Xcode setup, HTTPS connection, simulator/device configuration and tests |

For local Web development, start with the Backend guide, then the Frontend guide. For iOS, follow the Mobile guide's HTTPS setup.

## Quality and verification

Backend checks cover financial rules, architecture boundaries, API behavior and PostgreSQL integration. Web tests cover client behavior and components, with generated API client checks. Mobile tests cover shared application logic and API contracts, alongside Debug and Release simulator builds.

GitHub Actions runs the application checks on pull requests and branch updates. Manual role-based acceptance testing complements automated verification.

## Scope

The project implements an educational settlement MVP with Web and iOS clients. Bank statements and payout confirmation are simulated. Production banking integrations, foreign exchange, partial refunds, chargebacks and production availability guarantees are outside the current scope.

## Further documentation

- [Architecture decisions](backend/docs/architecture/)
- [Database and migrations](backend/docs/development/database.md)
- [Financial configuration](backend/docs/development/knowledge-configuration.md)
- [Settlements](backend/docs/development/settlements.md), [clearing](backend/docs/development/clearing.md) and [reports](backend/docs/development/reports.md)
- [Web user guide](frontend/docs/user-guide.md)
- [Mobile implementation guide](mobile/docs/implementation.md)
- [Backend demonstration and delivery runbook](backend/docs/development/delivery-runbook.md)
