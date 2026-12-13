import { useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import type { EscrowHoldResponse } from '@/api/generated/model';
import { pageSummary, usePagedList } from '@/api/paged';
import { FindById } from '@/components/FindById';
import { Page } from '@/components/shell/Page';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Pagination } from '@/components/ui/Pagination';
import { TableSkeleton } from '@/components/ui/Skeleton';
import { EmptyState, ErrorState } from '@/components/ui/States';
import { Tabs } from '@/components/ui/Tabs';
import { useIdentity, usePermission } from '@/features/auth/authContext';
import { isPayeeOnly } from '@/lib/roles';
import { EscrowTable } from './EscrowTable';
import type { HoldFilter } from './holdStatus';
import { ReleaseDueDialog } from './ReleaseDueDialog';
import { ReleaseHoldDialog } from './ReleaseHoldDialog';
import { useEscrowCounts } from './useEscrowCounts';

const PAGE_SIZE = 20;
const FILTERS: Array<{ value: HoldFilter; label: string; empty: string }> = [
  { value: 'all', label: 'All', empty: 'No escrow holds yet' },
  { value: 'due', label: 'Due', empty: 'No hold is due' },
  { value: 'held', label: 'Held', empty: 'No held holds' },
  { value: 'released', label: 'Released', empty: 'No released holds' },
  { value: 'refunded', label: 'Refunded', empty: 'No refunded holds' },
];

function isFilter(value: string | null): value is HoldFilter {
  return FILTERS.some((item) => item.value === value);
}

/**
 * Escrow (design 05): the holds the identity may read (GET /v1/escrow), filtered by status on the
 * server and ordered by release date. Roles that release holds start on the due ones; a payee
 * sees only their own holds.
 */
export function EscrowPage() {
  const navigate = useNavigate();
  const canRelease = usePermission('releaseEscrow');
  const payee = isPayeeOnly(useIdentity().roles);
  const [params, setParams] = useSearchParams();
  const requested = params.get('status');
  const filter: HoldFilter = isFilter(requested) ? requested : canRelease ? 'due' : 'all';
  const [offset, setOffset] = useState(0);
  const [releasing, setReleasing] = useState<EscrowHoldResponse | null>(null);
  const [releaseDueOpen, setReleaseDueOpen] = useState(false);

  const counts = useEscrowCounts();
  const list = usePagedList<EscrowHoldResponse>('/v1/escrow', { ...(filter === 'all' ? {} : { state: filter }), offset, limit: PAGE_SIZE });
  const holds = list.data?.items ?? [];
  const total = list.data?.total ?? null;

  const changeFilter = (next: HoldFilter) => {
    setOffset(0);
    setParams({ status: next });
  };

  return (
    <Page
      title="Escrow"
      actions={canRelease && <Button icon="lock_open" onClick={() => setReleaseDueOpen(true)}>Release due holds</Button>}
      refreshable
    >
      <Card className="overflow-hidden">
        <div className="flex flex-col-reverse gap-3 border-b border-outline-variant px-5 pt-3 lg:flex-row lg:items-center lg:justify-between lg:pt-0">
          <Tabs
            label="Hold status"
            className="border-b-0"
            items={FILTERS.map(({ value, label }) => ({
              value,
              label: <>{label}{counts.data && <span className="tnum ml-1.5 text-on-surface-variant">{counts.data[value].toLocaleString('en-US')}</span>}</>,
            }))}
            value={filter}
            onChange={changeFilter}
          />
          <FindById noun="hold" onFind={(id) => void navigate(`/escrow/holds/${id}`)} />
        </div>
        {list.isPending ? (
          <TableSkeleton columns={5} />
        ) : list.isError ? (
          <ErrorState error={list.error} onRetry={() => void list.refetch()} />
        ) : holds.length === 0 && offset === 0 ? (
          <EmptyState
            icon="lock_clock"
            title={FILTERS.find((item) => item.value === filter)?.empty ?? 'No holds'}
            description={filter === 'due' ? 'Due holds are also released automatically every minute.' : 'Escrow holds are created when a fee profile holds part of a payee’s share.'}
          />
        ) : (
          <>
            <EscrowTable holds={holds} canRelease={canRelease} ownHolds={payee} onRelease={setReleasing} />
            <Pagination
              summary={pageSummary(offset, holds.length, total, 'holds')}
              hasPrevious={offset > 0}
              hasNext={total === null ? holds.length === PAGE_SIZE : offset + holds.length < total}
              onPrevious={() => setOffset(Math.max(0, offset - PAGE_SIZE))}
              onNext={() => setOffset(offset + PAGE_SIZE)}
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
