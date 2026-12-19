import { useState } from 'react';
import { Link, useParams } from 'react-router';
import { useReadEscrowHold } from '@/api/generated/endpoints/escrow/escrow';
import type { EscrowHoldResponse } from '@/api/generated/model';
import { Page } from '@/components/shell/Page';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { IdValue } from '@/components/ui/CopyButton';
import { Banner, KeyValue } from '@/components/ui/Layout';
import { Money } from '@/components/ui/Money';
import { KpiSkeleton } from '@/components/ui/Skeleton';
import { ErrorState } from '@/components/ui/States';
import { Timeline, type TimelineStep } from '@/components/ui/Timeline';
import { usePermission } from '@/features/auth/authContext';
import { PartyLink } from '@/features/settlements/detail/PartyName';
import { settlementReference } from '@/features/settlements/reference';
import { formatDateTime, formatRelative, shortId } from '@/lib/format';
import { formatMoneyValue } from '@/lib/money';
import { holdStatus, isDue } from './holdStatus';
import { ReleaseHoldDialog } from './ReleaseHoldDialog';

function lifecycle(hold: EscrowHoldResponse): TimelineStep[] {
  const due = isDue(hold);
  const ended = Date.parse(hold.dueAtUtc) <= Date.now();
  const steps: TimelineStep[] = [
    { title: 'Held when the settlement posted', detail: 'Part of the payee’s allocation, kept in their escrow account.', icon: 'lock', state: 'done' },
    {
      title: ended ? 'Hold period ended' : 'Hold period ends',
      detail: `${formatDateTime(hold.dueAtUtc)} (${formatRelative(hold.dueAtUtc)})`,
      icon: 'event',
      state: ended || hold.state !== 'Held' ? 'done' : 'current',
    },
  ];
  if (hold.state === 'Released') {
    const when = hold.releasedAtUtc ? `${formatDateTime(hold.releasedAtUtc)} · ` : '';
    steps.push({ title: 'Released to the payee’s payable balance', detail: `${when}Journal reference ESCROW-RELEASE:${hold.id}`, icon: 'lock_open', state: 'done' });
  } else if (hold.state === 'Refunded') {
    steps.push({ title: 'Reversed by a full refund of the settlement', detail: 'A refunded hold can no longer be released.', icon: 'undo', state: 'stopped' });
  } else {
    steps.push({ title: due ? 'Ready to release' : 'Released after the hold period', detail: due ? 'A finance operator or the scheduler releases it in full.' : 'Releasing earlier is not possible.', icon: 'lock_open', state: due ? 'current' : 'upcoming' });
  }
  return steps;
}

/** One escrow hold (GET /v1/escrow/holds/{id}): amount, state, due date, lifecycle and release. */
export function HoldDetailPage() {
  const { id = '' } = useParams();
  const hold = useReadEscrowHold(id);
  const canRelease = usePermission('releaseEscrow');
  const [releasing, setReleasing] = useState<EscrowHoldResponse | null>(null);
  const reference = `Hold ${shortId(id)}`;

  return (
    <Page title="Escrow hold" breadcrumbs={[{ label: 'Escrow', to: '/escrow' }, { label: reference, mono: true }]} refreshable>
      {hold.isPending ? (
        <div className="grid gap-5 xl:grid-cols-12"><KpiSkeleton className="xl:col-span-8" /><KpiSkeleton className="xl:col-span-4" /></div>
      ) : hold.isError ? (
        <Card><ErrorState error={hold.error} onRetry={() => void hold.refetch()} /></Card>
      ) : (
        <div className="grid grid-cols-12 gap-5">
          <div className="col-span-12 flex flex-col gap-5 xl:col-span-8">
            <Card className="p-5 sm:p-6">
              <div className="flex items-start justify-between gap-3">
                <p className="font-label text-label-lg text-on-surface-variant">Amount held</p>
                <Badge tone={holdStatus(hold.data).tone}>{holdStatus(hold.data).label}</Badge>
              </div>
              <p className="mt-3"><Money value={hold.data.held} size="display-lg" /></p>
              <p className="mt-2 text-body-md text-on-surface-variant">
                {hold.data.state === 'Held' ? `Releasable ${formatRelative(hold.data.dueAtUtc)}` : `Released amount ${formatMoneyValue(hold.data.released)}`}
              </p>
              {canRelease && isDue(hold.data) && (
                <Button className="mt-5" icon="lock_open" onClick={() => setReleasing(hold.data)}>Release hold</Button>
              )}
            </Card>
            <Card className="p-5 sm:p-6">
              <h2 className="font-title text-title-lg text-on-surface">Lifecycle</h2>
              <div className="mt-5"><Timeline steps={lifecycle(hold.data)} /></div>
            </Card>
          </div>
          <div className="col-span-12 flex flex-col gap-5 xl:col-span-4">
            <Card className="p-5">
              <h2 className="font-title text-title-lg text-on-surface">Details</h2>
              <dl className="mt-4 flex flex-col gap-4">
                <KeyValue label="Payee"><PartyLink partyId={hold.data.partyId} /></KeyValue>
                <KeyValue label="Settlement">
                  <Link to={`/settlements/${hold.data.settlementId}`} className="font-mono text-mono-md text-primary hover:underline">
                    {settlementReference({ id: hold.data.settlementId, tradeId: hold.data.tradeId ?? null })}
                  </Link>
                </KeyValue>
                <KeyValue label="Due (UTC)"><span className="tnum">{formatDateTime(hold.data.dueAtUtc)}</span></KeyValue>
                {hold.data.releasedAtUtc && <KeyValue label="Released (UTC)"><span className="tnum">{formatDateTime(hold.data.releasedAtUtc)}</span></KeyValue>}
                <KeyValue label="Hold ID"><IdValue value={hold.data.id} /></KeyValue>
                {hold.data.state === 'Released' && <KeyValue label="Journal reference"><span className="break-all font-mono text-mono-md">ESCROW-RELEASE:{hold.data.id}</span></KeyValue>}
              </dl>
            </Card>
            <Banner title="How escrow works">
              <p className="mt-1">A share of the payee’s allocation is held for the profile’s hold days after the trade. Release is always in full, posts Dr escrow / Cr payable, and the amount then becomes available for the next payout batch.</p>
            </Banner>
          </div>
        </div>
      )}
      <ReleaseHoldDialog hold={releasing} onClose={() => setReleasing(null)} />
    </Page>
  );
}
