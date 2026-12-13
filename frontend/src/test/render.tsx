import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render } from '@testing-library/react';
import type { ReactElement } from 'react';
import { MemoryRouter } from 'react-router';
import { ToastProvider } from '@/components/ui/Toast';
import { AuthContext, type AuthContextValue } from '@/features/auth/authContext';
import type { Session } from '@/lib/session';
import { ThemeProvider } from '@/lib/theme';

export function sessionFor(roles: string[], overrides: Partial<Session['identity']> = {}): Session {
  return {
    token: 'test-token',
    expiresAtUtc: '2099-01-01T00:00:00Z',
    identity: { id: 'user-1', username: 'finance', roles, clientId: null, partyId: null, ...overrides },
  };
}

/** Renders with the app's providers; the auth context is supplied directly (no network sign-in). */
export function renderWithProviders(ui: ReactElement, options: { auth?: Partial<AuthContextValue>; route?: string } = {}) {
  const queryClient = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  const auth: AuthContextValue = { session: null, signIn: () => Promise.resolve(), signOut: () => undefined, ...options.auth };
  return render(
    <ThemeProvider>
      <QueryClientProvider client={queryClient}>
        <ToastProvider>
          <MemoryRouter initialEntries={[options.route ?? '/']}>
            <AuthContext.Provider value={auth}>{ui}</AuthContext.Provider>
          </MemoryRouter>
        </ToastProvider>
      </QueryClientProvider>
    </ThemeProvider>,
  );
}
