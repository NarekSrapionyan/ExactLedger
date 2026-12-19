import type { MaterialSymbol } from 'material-symbols';
import { Link } from 'react-router';
import { useGetV1FeeProfiles, useGetV1Rules } from '@/api/generated/endpoints/configuration/configuration';
import { useListSettlements } from '@/api/generated/endpoints/settlements/settlements';
import { QueryView } from '@/components/QueryView';
import { Page } from '@/components/shell/Page';
import { Badge } from '@/components/ui/Badge';
import { Card, CardHeader } from '@/components/ui/Card';
import { Icon } from '@/components/ui/Icon';
import { EmptyState } from '@/components/ui/States';
import { useIdentity, usePermission } from '@/features/auth/authContext';
import { SettlementTable } from '@/features/settlements/SettlementTable';

interface Action {
  to: string;
  icon: MaterialSymbol;
  title: string;
  description: string;
}

function greeting(now: Date = new Date()): string {
  const hour = now.getHours();
  if (hour >= 5 && hour < 12) {
    return 'Good morning';
  }
  return hour >= 12 && hour < 18 ? 'Good afternoon' : 'Good evening';
}

function ActionTile({ action }: { action: Action }) {
  return (
    <Link to={action.to} className="group flex items-start gap-3 rounded-md border border-outline-variant bg-surface-container-lowest p-4 transition-colors duration-state-change hover:border-primary hover:bg-surface-container-low">
      <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-primary-container text-on-primary-container"><Icon name={action.icon} /></span>
      <span className="min-w-0 flex-1">
        <span className="block font-label text-label-lg text-on-surface group-hover:text-primary">{action.title}</span>
        <span className="block text-body-sm text-on-surface-variant">{action.description}</span>
      </span>
    </Link>
  );
}

/** Drafts waiting for validation and publication, for configuration roles. */
function PendingDrafts() {
  const profiles = useGetV1FeeProfiles();
  const rules = useGetV1Rules();
  const drafts = [
    ...(profiles.data ?? []).filter((item) => !item.publishedAtUtc).map((item) => ({ id: item.id, to: `/admin/profiles/${item.id}/view`, title: `${item.content.corporateCode} v${String(item.content.version)}`, kind: 'Fee profile' })),
    ...(rules.data ?? []).filter((item) => !item.publishedAtUtc).map((item) => ({ id: item.id, to: `/admin/rules/${item.id}/view`, title: `${item.content.regionCode}-${item.content.deductionTypeCode} v${String(item.content.version)}`, kind: 'Regional rule' })),
  ];
  return (
    <Card className="overflow-hidden">
      <CardHeader title="Drafts awaiting publication" description="Validate each draft against its examples, then publish it." />
      <QueryView query={profiles} isEmpty={() => drafts.length === 0} empty={<EmptyState icon="task_alt" title="No open drafts" description="Every configuration version is published." className="py-8" />}>
        {() => (
          <ul className="divide-y divide-outline-variant border-t border-outline-variant">
            {drafts.map((draft) => (
              <li key={draft.id}>
                <Link to={draft.to} className="flex items-center justify-between gap-3 px-5 py-3 hover:bg-surface-container-low">
                  <span className="min-w-0">
                    <span className="block truncate font-mono text-mono-md text-on-surface">{draft.title}</span>
                    <span className="block text-body-sm text-on-surface-variant">{draft.kind}</span>
                  </span>
                  <Badge tone="warning">Draft</Badge>
                </Link>
              </li>
            ))}
          </ul>
        )}
      </QueryView>
    </Card>
  );
}

/**
 * Home for roles without the financial overview (Integrator, Configuration administrator,
 * Scheduler): the tasks the role can do, recent settlements and open configuration drafts.
 */
export function WorkspaceHomePage() {
  const identity = useIdentity();
  const canSubmit = usePermission('submitTradeOrRefund');
  const canReadSettlements = usePermission('readSettlement');
  const canReadConfiguration = usePermission('readConfiguration');
  const canManage = usePermission('manageConfiguration');
  const canClear = usePermission('runClearing');
  const canAudit = usePermission('readAudit');
  const settlements = useListSettlements({ limit: 5 }, { query: { enabled: canReadSettlements } });

  const actions: Action[] = [
    ...(canSubmit ? [{ to: '/settlements/new', icon: 'add_card' as const, title: 'New settlement', description: 'Submit a captured trade for exact distribution.' }] : []),
    ...(canReadSettlements ? [{ to: '/settlements', icon: 'receipt_long' as const, title: 'Settlements', description: 'Every posted trade with its breakdown and verification.' }] : []),
    ...(canManage ? [{ to: '/admin?section=participants', icon: 'group_add' as const, title: 'Register a participant', description: 'Sellers, affiliates and processors get ledger accounts.' }] : []),
    ...(canReadConfiguration ? [{ to: '/admin?section=profiles', icon: 'tune' as const, title: 'Fee profiles', description: 'Commission, processor fee and escrow terms.' }] : []),
    ...(canClear ? [{ to: '/clearing', icon: 'account_balance' as const, title: 'Clearing & payouts', description: 'Prepare and export the daily batch.' }] : []),
    ...(canAudit ? [{ to: '/audit', icon: 'history' as const, title: 'Audit history', description: 'Who changed or posted what, and when.' }] : []),
    { to: '/help', icon: 'help', title: 'Help', description: 'Your role’s tasks and the ledger terms.' },
  ];

  return (
    <Page title={`${greeting()}, ${identity.username}`} refreshable>
      {identity.clientId && (
        <p className="mb-5 text-body-md text-on-surface-variant">
          You submit trades for the integration client <span className="font-mono text-mono-md text-on-surface">{identity.clientId}</span>. Each trade ID can be settled once.
        </p>
      )}
      <div className="mb-6 grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
        {actions.map((action) => <ActionTile key={action.to} action={action} />)}
      </div>
      <div className="grid gap-5 xl:grid-cols-12">
        {canReadSettlements && (
          <Card className={canReadConfiguration ? 'overflow-hidden xl:col-span-8' : 'overflow-hidden xl:col-span-12'}>
            <CardHeader
              title="Recent settlements"
              action={<Link to="/settlements" className="font-label text-label-md text-primary hover:underline">View all</Link>}
            />
            <QueryView
              query={settlements}
              isEmpty={(data) => data.items.length === 0}
              empty={<EmptyState icon="receipt_long" title="No settlements yet" description={canSubmit ? 'Submit your first trade to see its distribution here.' : 'Settlements appear once trades are submitted.'} />}
            >
              {(data) => <SettlementTable items={data.items} payeeView={false} />}
            </QueryView>
          </Card>
        )}
        {canReadConfiguration && <div className="xl:col-span-4"><PendingDrafts /></div>}
      </div>
    </Page>
  );
}
