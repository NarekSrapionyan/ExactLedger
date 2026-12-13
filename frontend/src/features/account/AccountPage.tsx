import { useEffect, useState } from 'react';
import { Link } from 'react-router';
import { Page } from '@/components/shell/Page';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card, CardHeader } from '@/components/ui/Card';
import { IdValue } from '@/components/ui/CopyButton';
import { Icon } from '@/components/ui/Icon';
import { Banner, KeyValue, Switch } from '@/components/ui/Layout';
import { useAuth } from '@/features/auth/authContext';
import { PartyLink } from '@/features/settlements/detail/PartyName';
import { formatDateTime, formatRelative, initials } from '@/lib/format';
import { can, PERMISSION_INFO, PERMISSIONS, roleLabel } from '@/lib/roles';
import { useTheme } from '@/lib/themeContext';

/** Re-renders every 30 seconds so the session countdown stays current. */
function useNow(intervalMs = 30_000): number {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    const timer = window.setInterval(() => setNow(Date.now()), intervalMs);
    return () => window.clearInterval(timer);
  }, [intervalMs]);
  return now;
}

/** The signed-in identity: roles, bindings, what they allow, the session and appearance. */
export function AccountPage() {
  const { session, signOut } = useAuth();
  const { theme, toggleTheme } = useTheme();
  const now = useNow();
  if (!session) return null;
  const { identity, expiresAtUtc } = session;
  const minutesLeft = Math.max(0, Math.round((Date.parse(expiresAtUtc) - now) / 60_000));

  return (
    <Page title="Your account">
      <div className="grid grid-cols-12 gap-5">
        <div className="col-span-12 flex flex-col gap-5 xl:col-span-7">
          <Card className="p-5 sm:p-6">
            <div className="flex items-center gap-4">
              <span className="flex h-14 w-14 shrink-0 items-center justify-center rounded-full bg-secondary-container font-headline text-title-lg text-on-secondary-container">
                {initials(identity.username)}
              </span>
              <div className="min-w-0">
                <p className="truncate font-headline text-headline-md text-on-surface">{identity.username}</p>
                <div className="mt-1 flex flex-wrap gap-1.5">
                  {identity.roles.map((role) => <Badge key={role} tone="primary">{roleLabel([role])}</Badge>)}
                </div>
              </div>
            </div>
            <dl className="mt-6 grid gap-4 sm:grid-cols-2">
              <KeyValue label="Identity ID"><IdValue value={identity.id} short /></KeyValue>
              {identity.clientId && (
                <KeyValue label="Integration client">
                  <span className="font-mono text-mono-md">{identity.clientId}</span>
                  <p className="text-body-sm text-on-surface-variant">Trades you submit are settled for this client.</p>
                </KeyValue>
              )}
              {identity.partyId && (
                <KeyValue label="Participant">
                  <PartyLink partyId={identity.partyId} />
                  <p className="text-body-sm text-on-surface-variant">You see this participant’s allocations, holds and statements only.</p>
                </KeyValue>
              )}
            </dl>
          </Card>
          <Card className="overflow-hidden">
            <CardHeader title="What you can do" description="Granted by your roles. The server checks every request again." />
            <ul className="divide-y divide-outline-variant border-t border-outline-variant">
              {PERMISSIONS.map((permission) => {
                const granted = can(identity.roles, permission);
                return (
                  <li key={permission} className="flex items-center gap-3 px-5 py-3">
                    <Icon name={granted ? 'check_circle' : 'block'} filled={granted} className={granted ? 'text-success' : 'text-on-surface-variant'} />
                    <span className={granted ? 'text-body-md text-on-surface' : 'text-body-md text-on-surface-variant'}>{PERMISSION_INFO[permission]}</span>
                    <span className="sr-only">{granted ? 'Allowed' : 'Not allowed'}</span>
                  </li>
                );
              })}
            </ul>
          </Card>
        </div>
        <div className="col-span-12 flex flex-col gap-5 xl:col-span-5">
          <Card className="p-5 sm:p-6">
            <h2 className="font-title text-title-lg text-on-surface">Session</h2>
            <p className="mt-3 font-headline text-headline-md text-on-surface tnum">{minutesLeft} min left</p>
            <p className="mt-1 text-body-md text-on-surface-variant">
              Signed in until {formatDateTime(expiresAtUtc)} ({formatRelative(expiresAtUtc, now)}). Sessions last 30 minutes and cannot be extended; sign in again afterwards.
            </p>
            <Button variant="outline" icon="logout" className="mt-5" onClick={signOut}>Sign out</Button>
          </Card>
          <Card className="p-5 sm:p-6">
            <h2 className="mb-4 font-title text-title-lg text-on-surface">Appearance</h2>
            <Switch checked={theme === 'dark'} onChange={toggleTheme} label="Dark mode" description="Saved on this device." />
          </Card>
          <Banner title="New here?">
            <p className="mt-1">The help page explains each role’s tasks, how a settlement is distributed and the terms used in the ledger.</p>
            <Link to="/help" className="mt-2 inline-flex items-center gap-1 font-label text-label-md text-primary hover:underline">
              Open help <Icon name="arrow_forward" size={16} />
            </Link>
          </Banner>
        </div>
      </div>
    </Page>
  );
}
