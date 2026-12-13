# ExactLedger Backend

The backend owns payment splitting, double-entry accounting, escrow, refunds, clearing, authorization and audit history. Its REST API serves Web and iOS.

**Stack:** .NET 10, C# 14, ASP.NET Core, EF Core and PostgreSQL 17.

Run the commands below from `backend/`.

## First setup

Install and open Docker Desktop with Linux containers. This setup runs the API and database in Docker and does not require a local .NET SDK.

If `.env` does not exist, copy the template:

```powershell
Copy-Item .env.example .env
```

On macOS/Linux, use `cp .env.example .env`. Edit `.env` and set:

| Setting | Purpose |
| --- | --- |
| `POSTGRES_PASSWORD` | Database bootstrap password |
| `MIGRATION_PASSWORD` | Schema migration password |
| `APP_PASSWORD` | API database password |
| `SEED_PASSWORD` | Shared local demo account password; 16–256 characters |
| `JWT_SIGNING_KEY` | Base64-encoded random key of at least 32 bytes |

Choose separate database passwords using letters, digits, `_` and `-` to keep local configuration simple. Generate the signing key in PowerShell and paste the output into `JWT_SIGNING_KEY`:

```powershell
$bytes = New-Object byte[] 32
$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
$rng.GetBytes($bytes)
[Convert]::ToBase64String($bytes)
$rng.Dispose()
```

On macOS/Linux, use `openssl rand -base64 32`.

For a demo with manual escrow release and clearing, set `ESCROW_SCHEDULE_ENABLED=false` and `CLEARING_SCHEDULE_ENABLED=false`. Otherwise, the template enables both schedules.

Start the application:

```powershell
docker compose --profile app up --build -d
```

Startup runs PostgreSQL, migrations, demo account seeding and then the API. The `migrate` and `seed` containers exiting with code `0` is normal.

## Start and stop

After initial setup:

```powershell
docker compose --profile app up -d
```

| Service | Default address |
| --- | --- |
| Swagger UI | <http://localhost:8080/swagger> |
| OpenAPI JSON | <http://localhost:8080/openapi/v1.json> |
| Liveness check | <http://localhost:8080/health/live> |
| PostgreSQL | `localhost:5432`, database `exactledger` |

Swagger and OpenAPI are available in Development. Liveness checks the API process, not database readiness.

Stop while preserving database data:

```powershell
docker compose --profile app stop
```

Rebuild after backend code or migration changes:

```powershell
docker compose --profile app up --build -d
```

### Compose profiles

| Profile | Included services |
| --- | --- |
| `app` | Migrations, demo account seeding and API |
| `tools` | Migrations and demo account seeding |
| No profile | PostgreSQL |

PostgreSQL is also included when either profile starts. To start only the database, use `docker compose up -d postgres`.

## Demo accounts

All seeded accounts use your local `SEED_PASSWORD` from `.env`.

| Username | Role and access |
| --- | --- |
| `demo-admin` | Configuration Administrator + Finance Operator |
| `admin` | Manage participants, fee profiles and regional rules |
| `finance` | Financial operations, escrow release, clearing, reports and audit |
| `auditor` | Read permitted financial data, configuration and audit |
| `integrator` | Submit trades/refunds and read settlements for `demo-client-1` |
| `integrator-other` | Same access for `demo-client-2` |
| `payee-seller-1` | Own balances, settlement allocations, escrow and statements |
| `payee-seller-2` | Same access for the second seller |
| `scheduler` | Escrow release, clearing preparation and batch export |

`demo-admin` combines two roles, not all six. Public account registration is outside the current scope.

For Swagger, call `POST /v1/auth/login` with a seeded username and password, then use the returned access token in **Authorize** for protected requests.

A fresh database includes synthetic reference data and example configurations. Create transaction activity through the API or Web, or follow the [repeatable demo](docs/development/delivery-runbook.md).

## Develop and test

Install the SDK pinned in `global.json`. From this directory:

```powershell
dotnet restore ExactLedger.sln --locked-mode
dotnet build ExactLedger.sln -c Release --no-restore
dotnet test ExactLedger.sln -c Release --no-build --filter "Category!=PostgreSQL"
```

With Docker running, include PostgreSQL integration tests:

```powershell
dotnet test ExactLedger.sln -c Release --no-build
```

To run the API locally with PostgreSQL in Docker, follow [Database in Docker, API on the host](docs/development/local-docker.md#database-in-docker-api-on-the-host). This uses user secrets and `https://localhost:7243`; `dotnet run` does not automatically load Compose's `.env`.

## Troubleshooting

- **API does not start:** run `docker compose --profile app ps -a` and `docker compose logs api migrate seed postgres`.
- **Port already in use:** change `API_PORT` or `POSTGRES_PORT` in `.env`; update the frontend proxy if the API port changes.
- **Login fails:** use `SEED_PASSWORD`, not a database password. Check that `seed` exited successfully.
- **Changed database password does not work:** existing PostgreSQL roles keep their credentials. Follow the [database guide](docs/development/local-docker.md#stop-persistence-and-reset) before changing or resetting them.

## Documentation

- [Docker setup and host debugging](docs/development/local-docker.md)
- [Authentication and permissions](docs/development/authentication.md)
- [Database and migrations](docs/development/database.md)
- [Fee profiles and regional rules](docs/development/knowledge-configuration.md)
- [Settlements](docs/development/settlements.md), [clearing](docs/development/clearing.md) and [reports](docs/development/reports.md)
- [Client read contracts](docs/development/client-read-contracts.md)
- [Architecture decisions](docs/architecture/)
