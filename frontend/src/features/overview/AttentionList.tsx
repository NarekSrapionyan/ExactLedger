import { Link } from 'react-router';
import type { ClearingBatchResponse } from '@/api/generated/model';
import { Card, CardHeader } from '@/components/ui/Card';
import { Icon } from '@/components/ui/Icon';
import { Skeleton } from '@/components/ui/Skeleton';
import { formatDate } from '@/lib/format';
import { formatMoneyValue } from '@/lib/money';
import { batchLabel } from '@/features/clearing/batchState';
import { isDue } from '@/features/escrow/holdStatus';
import { useEscrowHolds } from '@/features/escrow/useEscrowHolds';

interface AttentionListProps {
  currency: string;
  batches: readonly ClearingBatchResponse[] | undefined;
  loading: boolean;
}

/** "Requires attention": unconfirmed clearing batches and due escrow holds of the currency. */
export function AttentionList({ currency, batches, loading }: AttentionListProps) {
  const open = (batches ?? []).filter((batch) => batch.currency === currency && batch.state !== 'Confirmed');
  const holds = useEscrowHolds();
  const due = holds.data?.holds.filter((hold) => hold.held.currency === currency && isDue(hold)).length;

  return (
    <Card className="overflow-hidden">
      <CardHeader title="Requires attention" />
      <div className="divide-y divide-outline-variant border-t border-outline-variant">
        {loading && (
          <div className="px-5 py-4">
            <Skeleton className="h-5 w-48" />
            <Skeleton className="mt-2 h-4 w-32" />
          </div>
        )}
        {open.map((batch) => (
          <Link key={batch.id} to={`/clearing/${batch.id}`} className="group flex items-start gap-3 px-5 py-3.5 transition-colors hover:bg-surface-container-low">
            <Icon name="account_balance" size={18} className="mt-0.5 text-on-surface-variant" />
            <span className="min-w-0 flex-1">
              <span className="block font-label text-label-lg text-on-surface">Clearing batch {batchLabel(batch)}</span>
              <span className="mt-0.5 block text-body-sm text-on-surface-variant">
                {batch.state === 'Exported' ? 'CSV exported · Awaiting simulated confirmation' : 'Prepared · Export the payout CSV'}
                {' · '}
                {formatDate(batch.businessDate)} · {formatMoneyValue(batch.total)}
              </span>
            </span>
            <Icon name="chevron_right" size={18} className="mt-0.5 text-outline group-hover:text-on-surface-variant" />
          </Link>
        ))}
        <Link to={due ? '/escrow?status=due' : '/escrow'} className="group flex items-start gap-3 px-5 py-3.5 transition-colors hover:bg-surface-container-low">
          <Icon name="schedule" size={18} className={due ? 'mt-0.5 text-warning' : 'mt-0.5 text-on-surface-variant'} />
          <span className="min-w-0 flex-1">
            <span className="block font-label text-label-lg text-on-surface">
              {due === undefined ? 'Escrow holds' : due === 0 ? `No ${currency} escrow hold is due` : `${due} due ${currency} escrow ${due === 1 ? 'hold' : 'holds'}`}
            </span>
            <span className="mt-0.5 block text-body-sm text-on-surface-variant">
              {due ? 'Their hold period has ended. Release them in full.' : 'Due holds are also released automatically every minute.'}
            </span>
          </span>
          <Icon name="chevron_right" size={18} className="mt-0.5 text-outline group-hover:text-on-surface-variant" />
        </Link>
        {!loading && batches !== undefined && open.length === 0 && (
          <p className="flex items-center gap-2 px-5 py-3.5 text-body-sm text-on-surface-variant">
            <Icon name="check_circle" size={18} className="text-success" />
            No {currency} clearing batch is waiting for action.
          </p>
        )}
      </div>
    </Card>
  );
}
