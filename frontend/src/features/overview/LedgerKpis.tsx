import { useGetV1LedgerTrialBalance } from '@/api/generated/endpoints/ledger/ledger';
import { useReadFinancialReport } from '@/api/generated/endpoints/reports/reports';
import type { ReportResponse } from '@/api/generated/model';
import { KpiCard } from '@/components/KpiCard';
import { Badge } from '@/components/ui/Badge';
import { KpiSkeleton } from '@/components/ui/Skeleton';
import { Money } from '@/components/ui/Money';
import { reportTotal, zeroAmount } from '@/features/reports/reportData';
import { monthStartUtc, todayUtc } from '@/lib/format';
import type { Currency } from '@/lib/money';

interface LedgerKpisProps {
  currency: Currency;
  accountBalances: ReportResponse | undefined;
  accountBalancesPending: boolean;
}

/**
 * Overview KPIs. Every figure is a total the backend computed: the trial balance, the reserved
 * payables (account-balances report total) and payouts confirmed this month (batch-summary total).
 * Aggregate "available for payout" and "held in escrow" across all payees are not offered by the
 * API, so they are not shown rather than summed in the browser (see docs/plan.md, API gaps).
 */
export function LedgerKpis({ currency, accountBalances, accountBalancesPending }: LedgerKpisProps) {
  const trial = useGetV1LedgerTrialBalance({ currency });
  const batchSummary = useReadFinancialReport('batch-summary', { currency, from: monthStartUtc(), to: todayUtc(), limit: 1 });

  if (trial.isPending || batchSummary.isPending || accountBalancesPending) {
    return (
      <div className="grid grid-cols-12 gap-5">
        <KpiSkeleton className="col-span-12 xl:col-span-6" />
        <KpiSkeleton className="col-span-6 xl:col-span-3" />
        <KpiSkeleton className="col-span-6 xl:col-span-3" />
      </div>
    );
  }

  // A currency with no postings has no trial-balance row: zero and balanced. A failed read is
  // neither, so it shows as not available instead of a zero, balanced ledger.
  const zero = { amount: zeroAmount(currency), currency };
  const trialRow = trial.data ? (trial.data.find((row) => row.currency === currency) ?? null) : undefined;
  const ledgerTotal = trialRow === undefined ? null : trialRow ? trialRow.debitTotal : zero;
  const confirmed = reportTotal(batchSummary.data, currency, 'paid');
  const instructed = reportTotal(batchSummary.data, currency, 'instructions');
  const reserved = reportTotal(accountBalances, currency, 'reserved');

  return (
    <div className="grid grid-cols-12 gap-5">
      <KpiCard
        hero
        className="col-span-12 xl:col-span-6"
        label="Confirmed payouts this month"
        value={confirmed}
        badge={<Badge tone="success">Paid</Badge>}
        footer={
          <div className="grid grid-cols-2 gap-6">
            <div>
              <p className="font-label text-label-md text-on-surface-variant">Payout instructions this month</p>
              <div className="mt-1">{instructed ? <Money value={instructed} size="title-lg" /> : '—'}</div>
            </div>
            <div>
              <p className="font-label text-label-md text-on-surface-variant">Ledger total (debits = credits)</p>
              <div className="mt-1">{ledgerTotal ? <Money value={ledgerTotal} size="title-lg" /> : '—'}</div>
            </div>
          </div>
        }
      />
      <KpiCard
        className="col-span-6 xl:col-span-3"
        label="Reserved for payout"
        value={reserved}
        note="Payables held for exported clearing batches"
      />
      <KpiCard
        className="col-span-6 xl:col-span-3"
        label="Trial balance"
        value={trialRow === undefined ? null : trialRow ? trialRow.creditTotal : zero}
        note={
          trialRow === undefined ? (
            <span className="flex flex-wrap items-center gap-x-2 gap-y-1">
              <Badge tone="error" icon="error">Could not load</Badge>
              <button type="button" className="font-label text-label-lg text-primary hover:underline" onClick={() => void trial.refetch()}>Retry</button>
            </span>
          ) : trialRow && !trialRow.isBalanced ? (
            <Badge tone="error" icon="error">Not balanced</Badge>
          ) : (
            <Badge tone="success" icon="check_circle">Debits equal credits</Badge>
          )
        }
      />
    </div>
  );
}
