# Project

React web frontend for ExactLedger. The backend is ASP.NET Core and already implemented.

- Backend source: `../backend` (read endpoints in `src/el.Api` and `docs/development/*.md` when the spec is unclear)
- API spec: `docs/openapi.json` (source of truth for endpoints and types; refresh with `npm run api:export`)
- Requirements: no separate file yet; the backend docs and `docs/design/exactledger-web-design/README.md` define behaviour
- Designs: `docs/design/exactledger-web-design/` — `web/` (desktop, ≥1024px, main target) and `mobile/` (390px) PNG + HTML pairs, numbered in flow order; `README.md` and `design-system.md` hold the rules.
  The designs define the screens, content and flows. The visual style was refined after them (see "Visual style" below), so match their layout, not their colours or fonts.
- Implementation plan: `docs/plan.md` (update the checklist as tasks are completed; it also lists the API gaps)
- User guide: `docs/user-guide.md` (end users, by role); keep it and `src/features/help/helpContent.ts` in step when a workflow changes
- Run the API with Docker Compose from `../backend` (`docs/development/local-docker.md`, API on http://localhost:8080); demo activity: `../backend/docs/development/delivery-runbook.md`
- CI: `../.github/workflows/frontend-ci.yml` (npm ci, generated-client check, lint, test, build)

Build mobile-first so phone widths (390px) match the `mobile/` designs, and use the `web/` designs from 1024px
(sidebar, tables, centered dialogs). Centered max-width container, no stretched forms.

# Stack

- React 18 + TypeScript (strict) + Vite
- Tailwind CSS 3 — design tokens (colors, fonts, radii, spacing) live in `tailwind.config.ts` and `src/styles/index.css` (CSS variables, light + dark), never hard-code hex values in components; opacity modifiers (`bg-x/50`) do not work with these variables
- Fonts: Geist and Geist Mono (`@fontsource-variable`), icons: Material Symbols Outlined
- React Router 7 for routing (pages are lazy-loaded in `src/routes/router.tsx`)
- TanStack Query for server state; no Redux
- Orval generates typed API hooks and models from `/docs/openapi.json` into `src/api/generated/` — never edit generated files by hand; regenerate with `npm run api:gen`
- React Hook Form + Zod for forms, matching the backend's validation rules
- Vitest + React Testing Library for tests

# Folder structure

```
frontend/src/
  api/            # axios instance, interceptors, generated client
  components/ui/  # reusable design-system components (Button, Input, Card, ...)
  components/     # composite components
  features/<x>/   # pages + feature-specific components and hooks
  routes/         # router config, protected route guard
  lib/            # helpers, auth storage, formatters
```

# Backend integration (ASP.NET Core)

- In dev, call the API through the Vite proxy (`/api` -> backend URL in `VITE_API_PROXY_TARGET`). The backend has
  no CORS policy, so production must also serve the app and the API from the same origin.
  The proxy uses `secure: false` because of the ASP.NET dev certificate.
- Base URL for production comes from `VITE_API_BASE_URL` (default `/api`).
- Auth: `POST /v1/auth/login` returns a 30-minute JWT; there are no refresh tokens or cookies. The session
  (token + `GET /v1/auth/me` identity) lives in sessionStorage; the axios interceptor attaches it, and a 401 or
  the token's expiry ends the session and redirects to /login. Roles drive navigation (`src/lib/roles.ts` mirrors
  the backend permission matrix).
- Errors are ProblemDetails with a stable `code`, a human `message`, a `correlationId` and, for validation, an
  `errors` map. Branch on `code`, show `message` (inline or in a toast); see `src/api/errors.ts`.
- JSON is camelCase; dates are ISO strings (shown in UTC). Money is `{ amount, currency }` with a decimal string:
  never convert it to a number or calculate with it in the browser (PRP C-07); format with `src/lib/money.ts`.
- Some responses have no schema in OpenAPI (draft create/update, CSV files); they are typed by hand in
  `src/api/configuration.ts` and `src/api/files.ts`.

# Rules

- Follow the screens and flows of the designs, in the visual style below. When a screen is done, check it at 1440px
  and at 390x844, in light and dark mode.
- Build or reuse components from `components/ui` before writing page-specific markup.
  Shared pieces to reuse: `Page` (header; `refreshable` adds the refresh button), `QueryView` (loading/empty/error),
  `IdValue` / `CopyButton` (IDs with copy), `FindById` (open a record by pasted ID), `Timeline`, `KpiCard`,
  `PartyName` / `PartyLink` (party name or short ID by role), `VersionHistory` (configuration versions).
- Add a page with `page(path, permission, load)` in `src/routes/router.tsx`; the permission must match the API's.
  Link records to their pages (settlements, holds, accounts, participants, batches, configuration versions).
- Every data screen handles loading, empty and error states.
- No `any`. No unused code. Keep components under ~200 lines; split if larger.
- Do one screen or feature per task. Do not start the next item in the plan unless asked.

# Visual style

Quiet and neutral, so the numbers stand out:

- Neutral greys, one ink-blue accent (`primary`) for primary actions and links. Status colours only in badges and
  small icons, never for whole rows or long text.
- Page title in the content area (no top bar on desktop); detail pages show breadcrumbs above the title.
  No role or section labels above titles.
- One primary button per page; row actions are small outline buttons. Amounts use the sans font with tabular
  numerals; only identifiers use the mono font.
- Sentence case everywhere, no uppercase labels. Keep help text short; longer explanations belong on the Help page.

# Commands

- `npm run dev` — start dev server
- `npm run api:export -- <api url>` — save the running API's OpenAPI document to `docs/openapi.json` (default http://localhost:8080); then `npm run api:gen` and commit both
- `npm run api:gen` — regenerate API client from the OpenAPI spec
- `npm run build` and `npm run lint` — must both pass before saying a task is done
- `npm run test` — run tests
