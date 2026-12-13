# ExactLedger

This directory contains the backend API, financial logic, PostgreSQL persistence, tests, Docker configuration, and backend documentation. Run all commands in the linked backend guides from this directory (`cd backend` from the repository root).

The .NET SDK is pinned by `global.json`. Start with:

```sh
dotnet restore ExactLedger.sln --locked-mode
dotnet build ExactLedger.sln --configuration Release --no-restore
dotnet test ExactLedger.sln --configuration Release --no-build --filter "Category!=PostgreSQL"
```

Run the full test suite with Docker available to include PostgreSQL integration tests. See the [repository overview](../README.md) for the Mobile and future Web clients.

ExactLedger is a billing and settlement engine for marketplaces, featuring precise multi-party payment splits, double-entry accounting, configurable fees, escrow, refunds, and automated reconciliation.

For local PostgreSQL and API startup, follow the [Docker Compose setup](docs/development/local-docker.md).

For versioned regional rules and corporate fee/escrow profiles, see the [configuration guide](docs/development/knowledge-configuration.md).

For captured-trade settlement, exact calculation trace and safe retries, see the [settlement guide](docs/development/settlements.md).

For financial reports and immutable CSV downloads, see the [reporting guide](docs/development/reports.md).

For participant/actor names, escrow filters and counts, paged totals, and account-register CSVs, see the [client read contracts](docs/development/client-read-contracts.md).

For a repeatable backend demonstration, backup/restore and performance checks, follow the [delivery runbook](docs/development/delivery-runbook.md).

For mobile dashboard lists, Admin participant setup and refund reasons, see the [backend acceptance contracts](docs/development/backend-acceptance.md).
