import { QueryClient } from '@tanstack/react-query';
import { ApiError } from './errors';

/** Retries only what can succeed on retry: a busy ledger (503 LEDGER_BUSY) or a network blip. */
function shouldRetry(failureCount: number, error: unknown): boolean {
  if (failureCount >= 2) {
    return false;
  }
  return error instanceof ApiError && (error.status === 503 || error.status === 0);
}

export function createQueryClient(): QueryClient {
  return new QueryClient({
    defaultOptions: {
      queries: {
        retry: shouldRetry,
        retryDelay: (attempt, error) =>
          error instanceof ApiError && error.retryAfterSeconds !== null ? error.retryAfterSeconds * 1000 : 1000 * (attempt + 1),
        staleTime: 15_000,
        refetchOnWindowFocus: false,
      },
      mutations: { retry: false },
    },
  });
}
