# ExactLedger Frontend

The React Web application for ExactLedger. It provides role-based access to settlements, escrow, clearing, financial reports, configuration and audit history.

**Stack:** React 18, TypeScript, Vite, Tailwind CSS, React Router, TanStack Query and an OpenAPI-generated client.

Financial calculations stay on the backend. The browser displays exact monetary strings returned by the API.

## First setup

Install Node.js 22.13 or later and start the API using the [Backend guide](../backend/README.md#first-setup).

Run from `frontend/` in PowerShell:

```powershell
npm.cmd ci
Copy-Item .env.example .env.local
npm.cmd run dev
```

Keep an existing `.env.local` if already configured. On macOS/Linux, use `npm` instead of `npm.cmd` and `cp` instead of `Copy-Item`.

Open <http://localhost:5173>. Sign in with `demo-admin` and the `SEED_PASSWORD` from `backend/.env`, or use another [demo account](../backend/README.md#demo-accounts).

## Everyday startup

Open Docker Desktop. In one terminal, from `backend/`:

```powershell
docker compose --profile app up -d
```

In another terminal, from `frontend/`:

```powershell
npm.cmd run dev
```

- Web: <http://localhost:5173>
- Swagger UI: <http://localhost:8080/swagger>

Keep the frontend terminal open. Press **Ctrl+C** to stop it. Stop the API and database separately with `docker compose --profile app stop` from `backend/`; data is preserved.

## API configuration

`frontend/.env.local` configures the development connection:

```dotenv
VITE_API_PROXY_TARGET=http://localhost:8080
VITE_API_BASE_URL=/api
```

Vite forwards browser requests from `/api/*` to the backend, removing `/api`. Restart Vite after changing these values.

If the API runs locally with `dotnet run`, set `VITE_API_PROXY_TARGET=https://localhost:7243`. See the [host API setup](../backend/docs/development/local-docker.md#database-in-docker-api-on-the-host).

## Development commands

Run from `frontend/`:

| Command | Purpose |
| --- | --- |
| `npm.cmd run dev` | Start the development server |
| `npm.cmd run lint` | Check code style and static rules |
| `npm.cmd test` | Run unit and component tests |
| `npm.cmd run build` | Check TypeScript and build into `dist/` |
| `npm.cmd run api:export -- <api-url>` | Update `docs/openapi.json` from a running Development API |
| `npm.cmd run api:gen` | Regenerate the API client |

After API contract changes, export the document and regenerate the client. Commit both outputs; generated client files should not be edited manually. CI checks generation, lint, tests and build.

## Troubleshooting

- **PowerShell blocks `npm.ps1`:** use `npm.cmd` as shown above.
- **`npm.cmd` is not found:** install Node.js and open a new terminal.
- **API requests fail or return 502:** check the API is running and the proxy target matches its address.
- **Login fails:** check the seed password and backend seed logs.
- **A page is unavailable:** navigation and actions depend on the signed-in role; the backend enforces permissions.

## Deployment

Build with `npm.cmd run build` and serve `dist/` over HTTPS. The host must return `index.html` for application routes and proxy `/api/*` to the backend with the prefix removed. Keep Web and API on the same origin; the backend does not provide cross-origin browser access.

## Documentation

- [User guide: workflows for each role](docs/user-guide.md)
- [Implementation plan](docs/plan.md)
- [Design references](docs/design/exactledger-web-design/README.md)
- [Backend API and demo accounts](../backend/README.md)
