import type { ReactNode } from 'react';
import { Link } from 'react-router';
import { useListEscrowHolds } from '@/api/generated/endpoints/escrow/escrow';
import { useReadSettlement } from '@/api/generated/endpoints/settlements/settlements';
import { isFullSettlement, isShareStep } from '@/api/settlement';
import { Card } from '@/components/ui/Card';
import { Icon } from '@/components/ui/Icon';
import { Mono } from '@/components/ui/Layout';
import { Money } from '@/components/ui/Money';
import { KpiSkeleton } from '@/components/ui/Skeleton';
import { ErrorState } from '@/components/ui/States';
import { formatDate, shortId } from '@/lib/format';
import { isZeroAmount } from '@/lib/money';

interface PayeeAllocationCardProps {
  settlementId: string;
  badge?: ReactNode;
  linkToDetail?: boolean;
}

/**
 * The payee's own allocation of one settlement: its share before escrow with the escrow hold and
 * the payable nested under it (part of the share, not extra). All values come from the payee's
 * whitelisted trace; platform and affiliate splits are never returned to a payee.
 */
export function PayeeAllocationCard({ settlementId, badge, linkToDetail = false }: PayeeAllocationCardProps) {
  const settlement = useReadSettlement(settlementId);
  const holds = useListEscrowHolds({ settlementId });

  if (settlement.isPending) return <KpiSkeleton />;
  if (settlement.isError) return <Card><ErrorState error={settlement.error} onRetry={() => void settlement.refetch()} /></Card>;

  const data = settlement.data;
  const steps = isFullSettlement(data) ? [] : data.trace;
  const share = steps.find((step) => isShareStep(step.step))?.result;
  const escrow = steps.find((step) => step.step === 'escrow')?.result;
  const payable = steps.find((step) => step.step === 'payable')?.result;
  const due = holds.data?.find((hold) => hold.state === 'Held')?.dueAtUtc;
  const reference = `STL-${shortId(data.id).toUpperCase()}`;

  return (
    <Card className="p-5 sm:p-6">
      <div className="flex items-start justify-between gap-3">
        {linkToDetail ? (
          <Link to={`/settlements/${data.id}`} className="font-mono text-mono-md text-primary hover:underline">{reference}</Link>
        ) : (
          <Mono className="text-on-surface-variant">{reference}</Mono>
        )}
        {badge}
      </div>
      <div className="mt-4 flex items-baseline justify-between gap-4">
        <p className="font-label text-title-md text-on-surface">{share && steps[0]?.step === 'affiliate' ? 'Affiliate allocation' : 'Seller allocation'}</p>
        {share && <Money value={share} size="title-lg" />}
      </div>
      <div className="mt-3 space-y-2 border-l-2 border-outline-variant pl-4">
        {escrow && !isZeroAmount(escrow.amount) && (
          <div className="flex justify-between gap-4 text-body-md text-on-surface-variant">
            <span>Held in escrow{due ? ` (releases ${formatDate(due)})` : ''}</span>
            <Money value={escrow} size="body" tone="muted" />
          </div>
        )}
        {payable && (
          <div className="flex justify-between gap-4 text-body-md text-on-surface-variant">
            <span>Payable to you</span>
            <Money value={payable} size="body" />
          </div>
        )}
      </div>
      <div className="mt-5 flex flex-wrap items-center justify-between gap-3 border-t border-outline-variant pt-4">
        <p className="flex items-center gap-2 text-body-sm text-on-surface-variant">
          <Icon name="visibility_lock" size={18} />
          Showing your permitted allocation only. Platform and affiliate splits are omitted.
        </p>
        {!linkToDetail && (
          <Link to={`/settlements/${data.id}/trace`} className="inline-flex items-center gap-1 font-label text-label-md text-primary hover:underline">
            Calculation steps <Icon name="arrow_forward" size={16} />
          </Link>
        )}
      </div>
    </Card>
  );
}
