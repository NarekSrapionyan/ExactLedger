/// <reference types="vite/client" />

interface ImportMetaEnv {
  /** Base URL the browser calls in production builds (default `/api`, same origin). */
  readonly VITE_API_BASE_URL?: string;
  /** Development only: where the Vite proxy forwards `/api` (default http://localhost:8080, the Docker Compose API). */
  readonly VITE_API_PROXY_TARGET?: string;
}

interface ImportMeta {
  readonly env: ImportMetaEnv;
}
