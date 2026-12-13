import { useQueryClient } from '@tanstack/react-query';
import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react';
import { useNavigate } from 'react-router';
import { login } from '@/api/generated/endpoints/authentication/authentication';
import type { MeResponse } from '@/api/generated/model';
import { http } from '@/api/http';
import { endSession, getSession, onSessionEnd, startSession, type Session } from '@/lib/session';
import { AuthContext, type AuthContextValue } from './authContext';

/**
 * Holds the signed-in session. Sign-in exchanges credentials for a 30-minute bearer token
 * (POST /v1/auth/login) and reads the identity's roles and bindings (GET /v1/auth/me).
 * When the token expires or the API rejects it, the user is sent back to sign-in.
 */
export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(getSession);
  const navigate = useNavigate();
  const queryClient = useQueryClient();

  useEffect(
    () =>
      onSessionEnd((reason) => {
        setSession(null);
        queryClient.clear();
        void navigate('/login', { replace: true, state: { reason } });
      }),
    [navigate, queryClient],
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
