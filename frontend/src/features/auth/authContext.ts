import { createContext, useContext } from 'react';
import { can, type Permission } from '@/lib/roles';
import type { Session, SessionIdentity } from '@/lib/session';

export interface AuthContextValue {
  session: Session | null;
  signIn: (username: string, password: string) => Promise<void>;
  signOut: () => void;
}

export const AuthContext = createContext<AuthContextValue | null>(null);

export function useAuth(): AuthContextValue {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used inside AuthProvider.');
  }
  return context;
}

/** The signed-in identity. Only use inside routes guarded by RequireAuth. */
export function useIdentity(): SessionIdentity {
  const { session } = useAuth();
  if (!session) {
    throw new Error('useIdentity requires a signed-in session.');
  }
  return session.identity;
}

/** Whether the signed-in identity's roles grant a permission. */
export function usePermission(permission: Permission): boolean {
  const { session } = useAuth();
  return session ? can(session.identity.roles, permission) : false;
}
