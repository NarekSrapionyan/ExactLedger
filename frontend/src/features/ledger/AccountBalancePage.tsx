import { Link, useParams, useSearchParams } from 'react-router';
import { useGetV1LedgerAccountsAccountIdBalance } from '@/api/generated/endpoints/ledger/ledger';
import { useReadFinancialReport } from '@/api/generated/endpoints/reports/reports';
import { KpiCard } from '@/components/KpiCard';
import { Page } from '@/components/shell/Page';
import { Badge } from '@/components/ui/Badge';
import { Card } from '@/components/ui/Card';
import { IdValue } from '@/components/ui/CopyButton';
import { Icon } from '@/components/ui/Icon';
import { Banner, KeyValue } from '@/components/ui/Layout';
import { KpiSkeleton } from '@/components/ui/Skeleton';
import { ErrorState } from '@/components/ui/States';
import { PartyLink } from '@/features/settlements/detail/PartyName';
import { shortId } from '@/lib/format';
import { GUID_PATTERN } from '@/lib/ids';
import { formatMoney, formatMoneyValue } from '@/lib/money';

const SIDE_HELP: Readonly<Record<string, string>> = {
  Debit: 'Asset-like account: debits increase the balance (for example the clearing bank account).',
  Credit: 'Liability or revenue account: credits increase the balance (payables, escrow, commission).',
};

/**
 * One ledger account (GET /v1/ledger/accounts/{id}/balance, Finance and Auditor): finalized debit
 * and credit totals and the balance on its normal side, plus the reservation and available amount
 * from the account-balances report.
 */
export function AccountBalancePage() {
  const { id = '' } = useParams();
  const [params] = useSearchParams();
  const partyParam = params.get('partyId') ?? '';
  const balance = useGetV1LedgerAccountsAccountIdBalance(id);
  const currency = balance.data?.balance.currency ?? '';
  const report = useReadFinancialReport(
    'account-balances',
    { currency, ...(GUID_PATTERN.test(partyParam) ? { partyId: partyParam } : {}), limit: 1000 },
    { query: { enabled: currency !== '' } },
  );
  const row = report.data?.rows.find((item) => item.accountId === id);
  const reference = `Account ${shortId(id)}`;

  return (
    <Page title="Ledger account" breadcrumbs={[{ label: 'Reports', to: '/reports?type=account-balances' }, { label: 'Account balances', to: '/reports?type=account-balances' }, { label: reference, mono: true }]} refreshable>
      {balance.isPending ? (
        <div className="grid gap-5 md:grid-cols-3"><KpiSkeleton /><KpiSkeleton /><KpiSkeleton /></div>
      ) : balance.isError ? (
        <Card><ErrorState error={balance.error} onRetry={() => void balance.refetch()} /></Card>
      ) : (
        <div className="flex flex-col gap-5">
          <div className="grid gap-5 md:grid-cols-3">
            <KpiCard hero label="Balance" value={balance.data.balance} icon="account_balance" note={`On the ${balance.data.normalSide.toLowerCase()} side`} />
            <KpiCard label="Debits (finalized)" value={balance.data.debitTotal} icon="south_west" />
            <KpiCard label="Credits (finalized)" value={balance.data.creditTotal} icon="north_east" />
          </div>
          <div className="grid gap-5 xl:grid-cols-12">
            <Card className="p-5 sm:p-6 xl:col-span-7">
              <h2 className="font-title text-title-lg text-on-surface">Account</h2>
              <dl className="mt-4 grid gap-4 sm:grid-cols-2">
                <KeyValue label="Account ID"><IdValue value={balance.data.accountId} /></KeyValue>
                <KeyValue label="Currency">{currency}</KeyValue>
                <KeyValue label="Type">{row?.accountType ? <Badge>{row.accountType}</Badge> : <span className="text-on-surface-variant">–</span>}</KeyValue>
                <KeyValue label="Participant">{row?.partyId ? <PartyLink partyId={row.partyId} /> : <span className="text-on-surface-variant">Platform account</span>}</KeyValue>
                <KeyValue label="Normal side" className="sm:col-span-2">
                  {balance.data.normalSide} · <span className="text-on-surface-variant">{SIDE_HELP[balance.data.normalSide] ?? ''}</span>
                </KeyValue>
                <KeyValue label="Net debit"><span className="tnum">{formatMoneyValue(balance.data.netDebit)}</span></KeyValue>
              </dl>
            </Card>
            <div className="flex flex-col gap-5 xl:col-span-5">
              {row && (row.reserved || row.available) && (
                <Card className="p-5 sm:p-6">
                  <h2 className="font-title text-title-lg text-on-surface">Payout position</h2>
                  <dl className="mt-4 grid gap-4 sm:grid-cols-2">
                    <KeyValue label="Reserved for a payout batch"><span className="tnum">{row.reserved ? formatMoney(row.reserved, currency) : '–'}</span></KeyValue>
                    <KeyValue label="Available for the next payout"><span className="tnum">{row.available ? formatMoney(row.available, currency) : '–'}</span></KeyValue>
                  </dl>
                </Card>
              )}
              <Banner title="Where do the movements come from?">
                <p className="mt-1">Every amount on this account was posted by a settlement, refund, escrow release or payout confirmation. The journal register lists each line with its immutable reference.</p>
                <Link to={`/reports?type=journal-register&currency=${currency}`} className="mt-2 inline-flex items-center gap-1 font-label text-label-md text-primary hover:underline">
                  Open the {currency} journal register <Icon name="arrow_forward" size={16} />
                </Link>
              </Banner>
            </div>
          </div>
        </div>
      )}
    </Page>
  );
}
