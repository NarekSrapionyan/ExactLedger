import { useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import type { EscrowHoldResponse } from '@/api/generated/model';
import { FindById } from '@/components/FindById';
import { Page } from '@/components/shell/Page';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Banner } from '@/components/ui/Layout';
import { Pagination } from '@/components/ui/Pagination';
import { TableSkeleton } from '@/components/ui/Skeleton';
import { EmptyState, ErrorState } from '@/components/ui/States';
import { Tabs } from '@/components/ui/Tabs';
import { usePermission } from '@/features/auth/authContext';
import { EscrowTable } from './EscrowTable';
import { matchesFilter, type HoldFilter } from './holdStatus';
import { ReleaseDueDialog } from './ReleaseDueDialog';
import { ReleaseHoldDialog } from './ReleaseHoldDialog';
import { compareByAttention, useEscrowHolds, useTradeIds } from './useEscrowHolds';

const PAGE_SIZE = 20;
const FILTERS: Array<{ value: HoldFilter; label: string }> = [
  { value: 'all', label: 'All' },
  { value: 'due', label: 'Due' },
  { value: 'held', label: 'Held' },
  { value: 'released', label: 'Released' },
  { value: 'refunded', label: 'Refunded' },
];

function isFilter(value: string | null): value is HoldFilter {
  return FILTERS.some((item) => item.value === value);
}

/**
 * Escrow (design 05): every hold the identity may read (GET /v1/escrow), with status tabs. Holds
 * that can be released are listed first. A payee sees only their own holds.
 */
export function EscrowPage() {
  const navigate = useNavigate();
  const canRelease = usePermission('releaseEscrow');
  const [params, setParams] = useSearchParams();
  const requested = params.get('status');
  const filter: HoldFilter = isFilter(requested) ? requested : 'all';
  const [page, setPage] = useState(0);
  const [releasing, setReleasing] = useState<EscrowHoldResponse | null>(null);
  const [releaseDueOpen, setReleaseDueOpen] = useState(false);

  const list = useEscrowHolds();
  const holds = list.data?.holds ?? [];
  // Due status is judged at the time the holds were read; refreshing re-reads them.
  const now = list.dataUpdatedAt;
  const counts = Object.fromEntries(FILTERS.map(({ value }) => [value, holds.filter((hold) => matchesFilter(hold, value, now)).length]));
  const matching = holds.filter((hold) => matchesFilter(hold, filter, now)).sort((a, b) => compareByAttention(a, b, now));
  const lastPage = Math.max(0, Math.ceil(matching.length / PAGE_SIZE) - 1);
  const current = Math.min(page, lastPage);
  const visible = matching.slice(current * PAGE_SIZE, (current + 1) * PAGE_SIZE);
  const tradeIds = useTradeIds(visible.map((hold) => hold.settlementId));

  const changeFilter = (next: HoldFilter) => {
    setPage(0);
    setParams(next === 'all' ? {} : { status: next });
  };

  return (
    <Page
      title="Escrow"
      actions={canRelease && <Button icon="lock_open" onClick={() => setReleaseDueOpen(true)}>Release due holds</Button>}
      refreshable
    >
      {list.data?.truncated && (
        <Banner className="mb-4">Showing the first {holds.length.toLocaleString('en-US')} holds by release date. Open older holds by ID.</Banner>
      )}
      <Card className="overflow-hidden">
        <div className="flex flex-col-reverse gap-3 border-b border-outline-variant px-5 pt-3 lg:flex-row lg:items-center lg:justify-between lg:pt-0">
          <Tabs
            label="Hold status"
            className="border-b-0"
            items={FILTERS.map(({ value, label }) => ({ value, label: <>{label}{list.data && <span className="tnum ml-1.5 text-on-surface-variant">{String(counts[value] ?? 0)}</span>}</> }))}
            value={filter}
            onChange={changeFilter}
          />
          <FindById noun="hold" onFind={(id) => void navigate(`/escrow/holds/${id}`)} />
        </div>
        {list.isPending ? (
          <TableSkeleton columns={5} />
        ) : list.isError ? (
          <ErrorState error={list.error} onRetry={() => void list.refetch()} />
        ) : visible.length === 0 ? (
          <EmptyState
            icon="lock_clock"
            title={filter === 'all' ? 'No escrow holds yet' : 'No holds with this status'}
            description="Escrow holds are created when a fee profile holds part of a payee's share."
          />
        ) : (
          <>
            <EscrowTable holds={visible} references={tradeIds} canRelease={canRelease} onRelease={setReleasing} />
            <Pagination
              summary={`Showing ${current * PAGE_SIZE + 1}–${current * PAGE_SIZE + visible.length} of ${matching.length} holds`}
              hasPrevious={current > 0}
              hasNext={current < lastPage}
              onPrevious={() => setPage(current - 1)}
              onNext={() => setPage(current + 1)}
              loading={list.isFetching}
            />
          </>
        )}
      </Card>
      <ReleaseHoldDialog hold={releasing} onClose={() => setReleasing(null)} />
      <ReleaseDueDialog open={releaseDueOpen} onClose={() => setReleaseDueOpen(false)} />
    </Page>
  );
}
