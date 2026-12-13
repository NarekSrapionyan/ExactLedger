import { useState } from 'react';
import { Link } from 'react-router';
import { useListEscrowHolds } from '@/api/generated/endpoints/escrow/escrow';
import type { EscrowHoldResponse } from '@/api/generated/model';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card, CardHeader } from '@/components/ui/Card';
import { Money } from '@/components/ui/Money';
import { TableSkeleton } from '@/components/ui/Skeleton';
import { EmptyState, ErrorState } from '@/components/ui/States';
import { usePermission } from '@/features/auth/authContext';
import { holdStatus, isDue } from '@/features/escrow/holdStatus';
import { ReleaseHoldDialog } from '@/features/escrow/ReleaseHoldDialog';
import { formatDate } from '@/lib/format';
import { PartyName } from './PartyName';

/** Escrow holds of one settlement, with release for due holds (Finance operator / Scheduler). */
export function HoldsCard({ settlementId }: { settlementId: string }) {
  const holds = useListEscrowHolds({ settlementId });
  const canRelease = usePermission('releaseEscrow');
  const [releasing, setReleasing] = useState<EscrowHoldResponse | null>(null);

  return (
    <Card className="overflow-hidden">
      <CardHeader title="Escrow holds" description="Held amounts are part of the beneficiary allocation, not extra." />
      {holds.isPending ? (
        <TableSkeleton rows={1} columns={3} />
      ) : holds.isError ? (
        <ErrorState error={holds.error} onRetry={() => void holds.refetch()} />
      ) : holds.data.length === 0 ? (
        <EmptyState icon="lock_open" title="No escrow hold" description="The profile holds no escrow for this settlement." className="py-8" />
      ) : (
        <ul className="divide-y divide-outline-variant border-t border-outline-variant">
          {holds.data.map((hold) => {
            const status = holdStatus(hold);
            return (
              <li key={hold.id} className="flex flex-wrap items-center gap-x-4 gap-y-2 px-5 py-4">
                <div className="min-w-0 flex-1">
                  <Link to={`/escrow/holds/${hold.id}`} className="hover:underline" title="Open hold details"><Money value={hold.held} size="title-md" /></Link>
                  <p className="mt-0.5 text-body-sm text-on-surface-variant"><PartyName partyId={hold.partyId} /> · due {formatDate(hold.dueAtUtc)}</p>
                </div>
                <Badge tone={status.tone}>{status.label}</Badge>
                {canRelease && isDue(hold) && <Button size="sm" onClick={() => setReleasing(hold)}>Release hold</Button>}
              </li>
            );
          })}
        </ul>
      )}
      <ReleaseHoldDialog hold={releasing} onClose={() => setReleasing(null)} />
    </Card>
  );
}
