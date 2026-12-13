import { useNavigate, useSearchParams } from 'react-router';
import { useListSettlements } from '@/api/generated/endpoints/settlements/settlements';
import { pageSummary } from '@/api/paged';
import { FindById } from '@/components/FindById';
import { QueryView } from '@/components/QueryView';
import { Page } from '@/components/shell/Page';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Pagination } from '@/components/ui/Pagination';
import { EmptyState } from '@/components/ui/States';
import { FilterChips } from '@/components/ui/Tabs';
import { useIdentity, usePermission } from '@/features/auth/authContext';
import { CURRENCIES, isCurrency } from '@/lib/money';
import { isPayeeOnly } from '@/lib/roles';
import { SettlementTable } from './SettlementTable';

const PAGE_SIZE = 20;
type CurrencyFilter = 'All' | (typeof CURRENCIES)[number];

/**
 * Settlements list (design 03). The API filters by currency and pages by offset; it has no text
 * search, status or seller column, so those design controls are not offered (docs/plan.md).
 */
export function SettlementsPage() {
  const identity = useIdentity();
  const navigate = useNavigate();
  const canSubmit = usePermission('submitTradeOrRefund');
  const payeeView = isPayeeOnly(identity.roles);
  const [params, setParams] = useSearchParams();
  const currencyParam = params.get('currency') ?? '';
  const currency: CurrencyFilter = isCurrency(currencyParam) ? currencyParam : 'All';
  const offset = Math.max(0, Number.parseInt(params.get('offset') ?? '0', 10) || 0);
  const query = useListSettlements({ ...(currency === 'All' ? {} : { currency }), offset, limit: PAGE_SIZE });

  const update = (next: { currency?: CurrencyFilter; offset?: number }) => {
    const nextCurrency = next.currency ?? currency;
    const nextOffset = next.offset ?? 0;
    setParams({ ...(nextCurrency === 'All' ? {} : { currency: nextCurrency }), ...(nextOffset > 0 ? { offset: String(nextOffset) } : {}) });
  };

  return (
    <Page
      title="Settlements"
      actions={canSubmit && <Button icon="add" onClick={() => void navigate('/settlements/new')}>New settlement</Button>}
      refreshable
    >
      <Card className="overflow-hidden">
        <div className="flex flex-wrap items-center justify-between gap-3 px-5 py-3">
          <FilterChips
            label="Currency"
            items={(['All', ...CURRENCIES] as const).map((value) => ({ value, label: value }))}
            value={currency}
            onChange={(value) => update({ currency: value })}
          />
          <FindById noun="settlement" onFind={(id) => void navigate(`/settlements/${id}`)} />
        </div>
        <QueryView
          query={query}
          isEmpty={(data) => data.items.length === 0}
          empty={
            <EmptyState
              icon="receipt_long"
              title={offset > 0 ? 'No more settlements' : 'No settlements found'}
              description={currency === 'All' ? 'Settlements appear here once a trade is submitted.' : `There are no ${currency} settlements yet.`}
              action={
                offset > 0 ? (
                  <Button variant="outline" onClick={() => update({ offset: 0 })}>Back to first page</Button>
                ) : canSubmit ? (
                  <Button icon="add" onClick={() => void navigate('/settlements/new')}>Submit your first trade</Button>
                ) : currency !== 'All' ? (
                  <Button variant="outline" onClick={() => update({ currency: 'All' })}>Show all currencies</Button>
                ) : undefined
              }
            />
          }
        >
          {(data) => (
            <>
              <SettlementTable items={data.items} payeeView={payeeView} />
              <Pagination
                summary={pageSummary(offset, data.items.length, data.totalCount === undefined ? null : Number(data.totalCount), 'settlements')}
                hasPrevious={offset > 0}
                hasNext={data.hasMore}
                onPrevious={() => update({ offset: Math.max(0, offset - PAGE_SIZE) })}
                onNext={() => update({ offset: offset + PAGE_SIZE })}
                loading={query.isFetching}
              />
            </>
          )}
        </QueryView>
      </Card>
    </Page>
  );
}
