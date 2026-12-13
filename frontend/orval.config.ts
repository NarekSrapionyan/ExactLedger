import { defineConfig } from 'orval';

// Generates typed models and TanStack Query hooks from the backend's OpenAPI document.
// Refresh the document with `npm run api:export` (needs a running API), then `npm run api:gen`.
export default defineConfig({
  exactledger: {
    input: { target: './docs/openapi.json' },
    output: {
      mode: 'tags-split',
      target: './src/api/generated/endpoints',
      schemas: './src/api/generated/model',
      client: 'react-query',
      httpClient: 'axios',
      clean: true,
      // Header parameters such as Idempotency-Key become function arguments.
      headers: true,
      override: {
        mutator: { path: './src/api/http.ts', name: 'apiRequest' },
        // GET operations become queries, every other method a mutation.
        query: { signal: true },
      },
    },
  },
});
