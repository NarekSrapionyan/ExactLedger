# ExactLedger

ExactLedger is a marketplace billing and settlement application with exact money arithmetic, double-entry accounting, configurable fees, escrow, refunds, and simulated bank clearing.

## Repository structure

| Directory | Contents | Setup |
| --- | --- | --- |
| `backend/` | .NET API, domain and application logic, PostgreSQL persistence, backend tests, Docker Compose, and backend documentation | [Backend README](backend/README.md) |
| `mobile/` | SwiftUI iOS application, Xcode project, and Swift tests | [Mobile README](mobile/README.md) |
| `frontend/` | Reserved for the future Web client | [Frontend README](frontend/README.md) |

The backend owns financial calculations, authorization, and ledger persistence. Clients use its authenticated REST API; they display the exact money strings returned by the server.

## Development

Run backend commands from `backend/` so the pinned .NET SDK, local tools, solution, and Compose configuration are found:

```sh
cd backend
dotnet restore ExactLedger.sln --locked-mode
dotnet build ExactLedger.sln --configuration Release --no-restore
```

For database and API startup, follow the [local setup guide](backend/docs/development/local-docker.md). Local environment settings belong in `backend/.env`, created from `backend/.env.example`; keep passwords and tokens out of Git.

For iOS setup and test commands, follow the [Mobile guide](mobile/README.md). Mobile builds require macOS and Xcode.

Shared GitHub Actions workflows live in `.github/workflows/`. Backend CI runs from `backend/`; Mobile CI tests and builds `mobile/`.
