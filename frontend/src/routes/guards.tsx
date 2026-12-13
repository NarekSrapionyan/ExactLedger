import type { ReactNode } from 'react';
import { Navigate, useLocation, useNavigate } from 'react-router';
import { Page } from '@/components/shell/Page';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { EmptyState } from '@/components/ui/States';
import { useAuth } from '@/features/auth/authContext';
import { can, isPayeeOnly, type Permission } from '@/lib/roles';

/** Routes inside require a session; otherwise go to sign-in and come back afterwards. */
export function RequireAuth({ children }: { children: ReactNode }) {
  const { session } = useAuth();
  const location = useLocation();
  if (!session) {
    return <Navigate to="/login" replace state={{ from: `${location.pathname}${location.search}` }} />;
  }
  return children;
}

/** Shows the page only when the identity's roles grant the permission the page's API needs. */
export function RequirePermission({ permission, children }: { permission: Permission; children: ReactNode }) {
  const { session } = useAuth();
  if (!session || !can(session.identity.roles, permission)) {
    return <NoAccess />;
  }
  return children;
}

/**
 * "/": the financial overview for roles that read balances, the payee overview for payees, and
 * the workspace home (tasks, recent settlements, drafts) for every other role.
 */
export function HomeRoute({ operator, payee, workspace }: { operator: ReactNode; payee: ReactNode; workspace: ReactNode }) {
  const { session } = useAuth();
  if (!session) return null;
  const { roles } = session.identity;
  if (isPayeeOnly(roles)) return payee;
  if (can(roles, 'readBalancesAndPayouts')) return operator;
  return workspace;
}

function HomeButton() {
  const navigate = useNavigate();
  return <Button variant="outline" icon="home" onClick={() => void navigate('/')}>Go to home</Button>;
}

export function NoAccess() {
  return (
    <Page title="Not available">
      <Card>
        <EmptyState
          icon="block"
          title="This page is not available for your role"
          description="Your access is managed by your organization administrator. Your account page lists what your roles allow."
          action={<HomeButton />}
        />
      </Card>
    </Page>
  );
}

export function NotFound() {
  return (
    <Page title="Page not found">
      <Card>
        <EmptyState icon="explore_off" title="This page does not exist" description="Check the address, or start again from your home page." action={<HomeButton />} />
      </Card>
    </Page>
  );
}
