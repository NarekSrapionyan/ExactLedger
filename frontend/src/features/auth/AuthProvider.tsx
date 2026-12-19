import { useQueryClient } from '@tanstack/react-query';
import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react';
import { login } from '@/api/generated/endpoints/authentication/authentication';
import type { MeResponse } from '@/api/generated/model';
import { http } from '@/api/http';
import { endSession, getSession, onSessionEnd, startSession, type Session } from '@/lib/session';
import { AuthContext, type AuthContextValue } from './authContext';

/**
 * Holds the signed-in session. Sign-in exchanges credentials for a 30-minute bearer token
 * (POST /v1/auth/login) and reads the identity's roles and bindings (GET /v1/auth/me).
 * When the token expires or the API rejects it, the session ends and the route guard sends the
 * user back to sign-in.
 */
export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(getSession);
  const queryClient = useQueryClient();

  // Without a session the route guard sends the user to sign-in (with the reason, see RequireAuth).
  useEffect(
    () =>
      onSessionEnd(() => {
        setSession(null);
        queryClient.clear();
      }),
    [queryClient],
  );

  // End the session exactly when the token expires.
  useEffect(() => {
    if (!session) {
      return undefined;
    }
    const remaining = Date.parse(session.expiresAtUtc) - Date.now();
    const timer = window.setTimeout(() => endSession('expired'), Math.max(remaining, 0));
    return () => window.clearTimeout(timer);
  }, [session]);

  const signIn = useCallback(
    async (username: string, password: string) => {
      const token = await login({ username, password });
      const me = await http.get<MeResponse>('/v1/auth/me', { headers: { Authorization: `Bearer ${token.accessToken}` } });
      const next: Session = { token: token.accessToken, expiresAtUtc: token.expiresAtUtc, identity: me.data };
      queryClient.clear();
      startSession(next);
      setSession(next);
    },
    [queryClient],
  );

  const signOut = useCallback(() => endSession('signed-out'), []);

  const value = useMemo<AuthContextValue>(() => ({ session, signIn, signOut }), [session, signIn, signOut]);
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}
