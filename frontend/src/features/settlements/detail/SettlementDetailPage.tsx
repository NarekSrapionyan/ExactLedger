import { useParams } from 'react-router';
import { useReadSettlement } from '@/api/generated/endpoints/settlements/settlements';
import { isFullSettlement } from '@/api/settlement';
import { Page } from '@/components/shell/Page';
import { Card } from '@/components/ui/Card';
import { KpiSkeleton } from '@/components/ui/Skeleton';
import { ErrorState } from '@/components/ui/States';
import { shortId } from '@/lib/format';
import { settlementReference } from '../reference';
import { FullSettlementView } from './FullSettlementView';
import { PayeeAllocationCard } from './PayeeAllocationCard';
import { HoldsCard } from './HoldsCard';

/** Settlement detail (design 04): full breakdown for full readers, own allocation for a payee. */
export function SettlementDetailPage() {
  const { id = '' } = useParams();
  const settlement = useReadSettlement(id);
  const data = settlement.data;
  // Full readers see the trade ID; a payee sees a short settlement ID. Nothing is guessed while loading.
  const reference = !data ? 'Settlement' : isFullSettlement(data) ? settlementReference({ id: data.id, tradeId: data.input.tradeId }) : `STL-${shortId(id).toUpperCase()}`;

  return (
    <Page title={reference} breadcrumbs={[{ label: 'Settlements', to: '/settlements' }]}>
      {settlement.isPending ? (
        <div className="grid gap-5 xl:grid-cols-12">
          <KpiSkeleton className="xl:col-span-8" />
          <KpiSkeleton className="xl:col-span-4" />
        </div>
      ) : settlement.isError || !data ? (
        <Card><ErrorState error={settlement.error} onRetry={() => void settlement.refetch()} /></Card>
      ) : isFullSettlement(data) ? (
        <FullSettlementView settlement={data} />
      ) : (
        <div className="grid gap-5 xl:grid-cols-12">
          <div className="xl:col-span-8"><PayeeAllocationCard settlementId={data.id} /></div>
          <div className="xl:col-span-4"><HoldsCard settlementId={data.id} /></div>
        </div>
      )}
    </Page>
  );
}
