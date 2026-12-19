import { useState } from 'react';
import { Link } from 'react-router';
import { useListClearingBatches } from '@/api/generated/endpoints/clearing/clearing';
import { useReadFinancialReport } from '@/api/generated/endpoints/reports/reports';
import { useListSettlements } from '@/api/generated/endpoints/settlements/settlements';
import { QueryView } from '@/components/QueryView';
import { Page } from '@/components/shell/Page';
import { Card, CardHeader } from '@/components/ui/Card';
import { EmptyState } from '@/components/ui/States';
import { SegmentedControl } from '@/components/ui/Tabs';
import { usePermission } from '@/features/auth/authContext';
import { SettlementTable } from '@/features/settlements/SettlementTable';
import { CURRENCIES, type Currency } from '@/lib/money';
import { AttentionList } from './AttentionList';
import { LedgerKpis } from './LedgerKpis';

/** Operator overview (design 02) for Finance operators and Auditors, one currency ledger at a time. */
export function OperatorOverviewPage() {
  const canRunClearing = usePermission('runClearing');
  const [currency, setCurrency] = useState<Currency>('USD');
  const settlements = useListSettlements({ currency, limit: 5 });
  const batches = useListClearingBatches({ limit: 50 }, { query: { enabled: canRunClearing } });
  const accountBalances = useReadFinancialReport('account-balances', { currency, limit: 1 });

  return (
    <Page
      title="Overview"
      refreshable
      actions={
        <SegmentedControl
          label="Ledger currency"
          items={CURRENCIES.map((value) => ({ value, label: value }))}
          value={currency}
          onChange={setCurrency}
          className="hidden sm:inline-flex"
        />
      }
    >
      <SegmentedControl
        label="Ledger currency"
        items={CURRENCIES.map((value) => ({ value, label: value }))}
        value={currency}
        onChange={setCurrency}
        fullWidth
        className="mb-4 sm:hidden"
      />

      <LedgerKpis currency={currency} accountBalances={accountBalances.data} accountBalancesPending={accountBalances.isPending} />

      <div className="mt-5 grid grid-cols-12 gap-5">
        <div className="col-span-12 xl:col-span-8">
          <Card className="overflow-hidden">
            <CardHeader
              title="Recent settlements"
              action={<Link to="/settlements" className="font-label text-label-lg text-primary hover:underline">See all</Link>}
            />
            <QueryView
              query={settlements}
              isEmpty={(data) => data.items.length === 0}
              empty={<EmptyState icon="receipt_long" title={`No ${currency} settlements yet`} description="Settlements appear here once an integrator submits a trade." />}
            >
              {(data) => <SettlementTable items={data.items} payeeView={false} />}
            </QueryView>
          </Card>
        </div>
        {/* Phones show what needs attention first (mobile design 02). */}
        <div className="order-first col-span-12 xl:order-none xl:col-span-4">
          <AttentionList currency={currency} batches={canRunClearing ? batches.data : undefined} loading={canRunClearing && batches.isPending} />
        </div>
      </div>
    </Page>
  );
}
