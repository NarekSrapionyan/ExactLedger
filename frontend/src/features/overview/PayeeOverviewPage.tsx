import { useState } from 'react';
import { Link } from 'react-router';
import { useReadFinancialReport } from '@/api/generated/endpoints/reports/reports';
import { useListSettlements } from '@/api/generated/endpoints/settlements/settlements';
import type { ReportResponse } from '@/api/generated/model';
import { KpiCard } from '@/components/KpiCard';
import { Page } from '@/components/shell/Page';
import { Card } from '@/components/ui/Card';
import { KpiSkeleton } from '@/components/ui/Skeleton';
import { EmptyState, ErrorState } from '@/components/ui/States';
import { SegmentedControl } from '@/components/ui/Tabs';
import { Badge } from '@/components/ui/Badge';
import { zeroAmount } from '@/features/reports/reportData';
import { PayeeAllocationCard } from '@/features/settlements/detail/PayeeAllocationCard';
import { CURRENCIES, isZeroAmount, type Currency, type MoneyValue } from '@/lib/money';

/** A single cell of the payee's own account row (account-balances is scoped to the signed party). */
function accountCell(report: ReportResponse | undefined, accountType: string, column: string, currency: string): MoneyValue {
  const row = report?.rows.find((item) => item.accountType === accountType && item.currency === currency);
  return { amount: row?.[column] ?? zeroAmount(currency), currency };
}

/** Payee overview (design 09): own available payable, escrow and reservations, plus the latest allocation. */
export function PayeeOverviewPage() {
  const [currency, setCurrency] = useState<Currency>('USD');
  const balances = useReadFinancialReport('account-balances', { currency, limit: 10 });
  const latest = useListSettlements({ currency, limit: 1 });
  const latestId = latest.data?.items[0]?.id;

  const available = accountCell(balances.data, 'Payable', 'available', currency);
  const reserved = accountCell(balances.data, 'Payable', 'reserved', currency);
  const escrow = accountCell(balances.data, 'Escrow', 'balance', currency);

  return (
    <Page
      title="Overview"
      refreshable
      actions={<SegmentedControl label="Ledger currency" items={CURRENCIES.map((value) => ({ value, label: value }))} value={currency} onChange={setCurrency} />}
    >
      {balances.isPending ? (
        <div className="grid grid-cols-12 gap-5">
          <KpiSkeleton className="col-span-12 xl:col-span-6" />
          <KpiSkeleton className="col-span-6 xl:col-span-3" />
          <KpiSkeleton className="col-span-6 xl:col-span-3" />
        </div>
      ) : balances.isError ? (
        <Card><ErrorState error={balances.error} onRetry={() => void balances.refetch()} /></Card>
      ) : (
        <div className="grid grid-cols-12 gap-5">
          <KpiCard hero className="col-span-12 xl:col-span-6" label="Your available for payout" value={available} badge={<span className="font-label text-label-md text-on-surface-variant">{currency}</span>} />
          <KpiCard
            className="col-span-6 xl:col-span-3"
            label="Your escrow holds"
            value={escrow}
            note={<Link to="/escrow" className="text-primary hover:underline">See release dates</Link>}
          />
          <KpiCard
            className="col-span-6 xl:col-span-3"
            label="Reserved for payout"
            value={reserved}
            note={isZeroAmount(reserved.amount) ? 'No batch pending' : 'In an exported clearing batch'}
          />
        </div>
      )}

      <div className="mt-5 grid grid-cols-12 gap-5">
        <div className="col-span-12 xl:col-span-8">
          {latest.isPending ? (
            <KpiSkeleton />
          ) : latestId ? (
            <PayeeAllocationCard settlementId={latestId} badge={<Badge tone="success">Your allocation</Badge>} linkToDetail />
          ) : (
            <Card>
              <EmptyState icon="receipt_long" title={`No ${currency} allocations yet`} description="Your share of each settlement appears here once it is posted." />
            </Card>
          )}
        </div>
      </div>
    </Page>
  );
}
