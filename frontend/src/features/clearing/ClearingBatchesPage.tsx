import { useState } from 'react';
import { useNavigate } from 'react-router';
import { useListClearingBatches } from '@/api/generated/endpoints/clearing/clearing';
import type { ClearingBatchResponse } from '@/api/generated/model';
import { QueryView } from '@/components/QueryView';
import { Page } from '@/components/shell/Page';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { DataTable, type Column } from '@/components/ui/DataTable';
import { Banner, Mono } from '@/components/ui/Layout';
import { Money } from '@/components/ui/Money';
import { Pagination } from '@/components/ui/Pagination';
import { EmptyState } from '@/components/ui/States';
import { usePermission } from '@/features/auth/authContext';
import { ReleaseDueDialog } from '@/features/escrow/ReleaseDueDialog';
import { formatDate, formatDateTime, plural } from '@/lib/format';
import { batchLabel, batchStateOf } from './batchState';
import { PrepareBatchDialog } from './PrepareBatchDialog';

const PAGE_SIZE = 20;

const COLUMNS: Column<ClearingBatchResponse>[] = [
  { key: 'batch', header: 'Batch', render: (batch) => <Mono className="text-on-surface group-hover:text-primary">{batchLabel(batch)}</Mono> },
  { key: 'date', header: 'Business date', render: (batch) => <span className="tnum whitespace-nowrap">{formatDate(batch.businessDate)}</span> },
  { key: 'state', header: 'State', render: (batch) => <Badge tone={batchStateOf(batch.state).tone}>{batchStateOf(batch.state).label}</Badge> },
  { key: 'instructions', header: 'Instructions', align: 'right', render: (batch) => <span className="tnum">{batch.instructions.length}</span> },
  { key: 'cut', header: 'Cut', render: (batch) => <span className="tnum whitespace-nowrap text-on-surface-variant">{formatDateTime(batch.cutAtUtc)}</span> },
  { key: 'total', header: 'Total', align: 'right', render: (batch) => <Money value={batch.total} /> },
];

/** Clearing batches (not designed; built from the shell/table patterns). One batch per cut, per currency. */
export function ClearingBatchesPage() {
  const navigate = useNavigate();
  const canReadBalances = usePermission('readBalancesAndPayouts');
  const [offset, setOffset] = useState(0);
  const [prepareOpen, setPrepareOpen] = useState(false);
  const [releaseOpen, setReleaseOpen] = useState(false);
  const batches = useListClearingBatches({ offset, limit: PAGE_SIZE });

  return (
    <Page
      title="Clearing & payouts"
      refreshable
      actions={
        <>
          {/* The Scheduler has no Escrow page; it releases due holds from here. */}
          {!canReadBalances && <Button variant="outline" icon="lock_open" onClick={() => setReleaseOpen(true)}>Release due escrow</Button>}
          <Button icon="add" onClick={() => setPrepareOpen(true)}>Prepare batch</Button>
        </>
      }
    >
      <Banner className="mb-5">
        Payments are simulated: exporting the CSV prepares payout instructions, and a batch is paid only after the simulated bank confirmation.
        Batches are also prepared automatically every day at 00:05 UTC.
      </Banner>
      <Card className="overflow-hidden">
        <QueryView
          query={batches}
          isEmpty={(data) => data.length === 0 && offset === 0}
          empty={<EmptyState icon="account_balance" title="No clearing batches yet" description="Prepare a batch to package the day's payable movements into payout instructions." action={<Button onClick={() => setPrepareOpen(true)}>Prepare batch</Button>} />}
        >
          {(data) => (
            <>
              <DataTable
                caption="Clearing batches"
                columns={COLUMNS}
                rows={data}
                rowKey={(batch) => batch.id}
                onRowClick={(batch) => void navigate(`/clearing/${batch.id}`)}
                renderMobile={(batch) => (
                  <div className="flex items-center justify-between gap-3">
                    <div>
                      <Mono className="text-on-surface">{batchLabel(batch)}</Mono>
                      <p className="mt-0.5 text-body-sm text-on-surface-variant">{formatDate(batch.businessDate)} · {plural(batch.instructions.length, 'instruction')}</p>
                    </div>
                    <div className="flex flex-col items-end gap-1">
                      <Money value={batch.total} />
                      <Badge tone={batchStateOf(batch.state).tone}>{batchStateOf(batch.state).label}</Badge>
                    </div>
                  </div>
                )}
              />
              <Pagination
                summary={data.length === 0 ? 'No more batches' : `Batches ${offset + 1}–${offset + data.length}`}
                hasPrevious={offset > 0}
                hasNext={data.length === PAGE_SIZE}
                onPrevious={() => setOffset(Math.max(0, offset - PAGE_SIZE))}
                onNext={() => setOffset(offset + PAGE_SIZE)}
                loading={batches.isFetching}
              />
            </>
          )}
        </QueryView>
      </Card>
      <PrepareBatchDialog open={prepareOpen} onClose={() => setPrepareOpen(false)} />
      <ReleaseDueDialog open={releaseOpen} onClose={() => setReleaseOpen(false)} />
    </Page>
  );
}
