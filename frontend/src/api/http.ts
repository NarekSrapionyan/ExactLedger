import axios, { type AxiosRequestConfig } from 'axios';
import { endSession, getSession } from '@/lib/session';
import { toApiError } from './errors';

/**
 * The single HTTP client. In development `/api` is proxied by Vite to the ASP.NET API; in
 * production VITE_API_BASE_URL points at the same-origin API path (the backend has no CORS).
 */
export const http = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL ?? '/api',
  headers: { Accept: 'application/json' },
  timeout: 30_000,
});

http.interceptors.request.use((config) => {
  const token = getSession()?.token;
  // Sign-in passes its fresh token explicitly; never replace a header the caller set.
  if (token && !config.headers.has('Authorization')) {
    config.headers.set('Authorization', `Bearer ${token}`);
  }
  return config;
});

/** The bearer token a request was sent with, if any. */
function sentToken(error: unknown): string | null {
  if (!axios.isAxiosError(error)) {
    return null;
  }
  const header = error.config?.headers?.Authorization;
  return typeof header === 'string' && header.startsWith('Bearer ') ? header.slice('Bearer '.length) : null;
}

http.interceptors.response.use(
  (response) => response,
  (error: unknown) => {
    const apiError = toApiError(error);
    // A rejected token ends the session that owns it. A 401 for an older session's token (a slow
    // request answered after signing out and in again) or for a failed sign-in leaves the current
    // session alone.
    const token = sentToken(error);
    const url = axios.isAxiosError(error) ? (error.config?.url ?? '') : '';
    if (apiError.status === 401 && !url.endsWith('/v1/auth/login') && token !== null && token === getSession()?.token) {
      endSession('expired');
    }
    return Promise.reject(apiError);
  },
);

/** Mutator used by the Orval-generated client (src/api/generated). Resolves to the response body. */
export const apiRequest = <T>(config: AxiosRequestConfig): Promise<T> =>
  http.request<T>(config).then((response) => response.data);

export default apiRequest;
