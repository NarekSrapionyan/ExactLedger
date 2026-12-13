import { useReadSettlementRefund } from '@/api/generated/endpoints/settlements/settlements';
import type { FullSettlementResponse } from '@/api/generated/model';
import { Badge } from '@/components/ui/Badge';
import { Card } from '@/components/ui/Card';
import { Money } from '@/components/ui/Money';
import { usePermission } from '@/features/auth/authContext';
import { formatFullDateTime } from '@/lib/format';
import { CalculationCard } from './CalculationCard';
import { ConfigurationCard } from './ConfigurationCard';
import { DistributionBreakdown } from './DistributionBreakdown';
import { HoldsCard } from './HoldsCard';
import { JournalCard } from './JournalCard';
import { RefundCard } from './RefundCard';

/** The full settlement view for Finance, Admin, Auditor and the owning Integrator. */
export function FullSettlementView({ settlement }: { settlement: FullSettlementResponse }) {
  const refund = useReadSettlementRefund(settlement.id, { query: { retry: false } });
  const canReadHolds = usePermission('readBalancesAndPayouts');
  const refunded = refund.isSuccess;

  return (
    <div className="grid grid-cols-12 gap-5">
      <div className="col-span-12 flex flex-col gap-5 xl:col-span-8">
        <Card className="p-5 sm:p-6">
          <div className="flex items-start justify-between gap-3">
            <p className="font-label text-label-lg text-on-surface-variant">Gross settlement</p>
            {refunded ? <Badge tone="error" icon="undo">Refunded</Badge> : <Badge tone="success">Posted</Badge>}
          </div>
          <p className="mt-3"><Money value={settlement.input.gross} size="display-lg" /></p>
          <p className="mt-2 text-body-md text-on-surface-variant tnum">
            Posted {formatFullDateTime(settlement.postedAtUtc)} · Client {settlement.clientId} · Region {settlement.input.regionCode}
          </p>
        </Card>
        <DistributionBreakdown settlement={settlement} />
        {canReadHolds && <HoldsCard settlementId={settlement.id} />}
      </div>
      <div className="col-span-12 flex flex-col gap-5 xl:col-span-4">
        <RefundCard settlement={settlement} refund={refund.data} refundLoading={refund.isPending} />
        <CalculationCard settlement={settlement} />
        <ConfigurationCard settlement={settlement} />
        <JournalCard settlement={settlement} />
      </div>
    </div>
  );
}
