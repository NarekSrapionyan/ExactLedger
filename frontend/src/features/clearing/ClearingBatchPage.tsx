import { useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { Link, useParams } from 'react-router';
import { downloadClearingExport } from '@/api/files';
import { useExportClearingBatch, useReadClearingBatch } from '@/api/generated/endpoints/clearing/clearing';
import type { ClearingBatchResponse } from '@/api/generated/model';
import { Page } from '@/components/shell/Page';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Banner } from '@/components/ui/Layout';
import { Money } from '@/components/ui/Money';
import { KpiSkeleton } from '@/components/ui/Skeleton';
import { ErrorState, InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { usePermission } from '@/features/auth/authContext';
import { saveTextFile } from '@/lib/download';
import { formatDate, plural } from '@/lib/format';
import { errorMessage } from '@/api/errors';
import { batchLabel, batchStateOf } from './batchState';
import { BatchStepper } from './BatchStepper';
import { ConfirmStatementDialog } from './ConfirmStatementDialog';
import { InstructionsTable } from './InstructionsTable';

function fileName(batch: ClearingBatchResponse): string {
  return `payout_instructions_${batch.currency.toLowerCase()}_${batch.businessDate}_cb${String(batch.cutSequence)}.csv`;
}

/** Clearing & payouts for one batch (design 06): prepare → export CSV → simulated confirmation. */
export function ClearingBatchPage() {
  const { batchId = '' } = useParams();
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const canConfirm = usePermission('confirmSimulatedBank');
  const canReadReports = usePermission('readLedger');
  const batch = useReadClearingBatch(batchId);
  const exporter = useExportClearingBatch();
  const [downloading, setDownloading] = useState(false);
  const [confirmOpen, setConfirmOpen] = useState(false);

  const download = async (data: ClearingBatchResponse) => {
    setDownloading(true);
    try {
      saveTextFile(await downloadClearingExport(data.id), fileName(data));
    } catch (error) {
      notify('error', 'Download failed', errorMessage(error));
    } finally {
      setDownloading(false);
    }
  };

  const exportCsv = async (data: ClearingBatchResponse) => {
    try {
      const exported = await exporter.mutateAsync({ id: data.id });
      await queryClient.invalidateQueries();
      await download(exported);
    } catch {
      // Shown inline below.
    }
  };

  if (batch.isPending) return <Page title="Clearing batch" breadcrumbs={[{ label: 'Clearing & payouts', to: '/clearing' }]}><KpiSkeleton /></Page>;
  if (batch.isError) return <Page title="Clearing batch" breadcrumbs={[{ label: 'Clearing & payouts', to: '/clearing' }]}><Card><ErrorState error={batch.error} onRetry={() => void batch.refetch()} /></Card></Page>;

  const data = batch.data;
  const state = batchStateOf(data.state);
  return (
    <Page
      title={<span className="flex flex-wrap items-center gap-3">Batch {batchLabel(data)} <Badge tone={state.tone}>{state.label}</Badge></span>}
      subtitle={`${data.currency} · business date ${formatDate(data.businessDate)}`}
      breadcrumbs={[{ label: 'Clearing & payouts', to: '/clearing' }, { label: batchLabel(data), mono: true }]}
      refreshable
      actions={
        <>
          {data.state === 'Prepared' ? (
            <Button variant="outline" icon="download" loading={exporter.isPending} onClick={() => void exportCsv(data)}>Export CSV</Button>
          ) : (
            <Button variant="outline" icon="download" loading={downloading} onClick={() => void download(data)}>Download CSV</Button>
          )}
          {canConfirm && data.state !== 'Confirmed' && (
            <Button disabled={data.state !== 'Exported'} title={data.state === 'Exported' ? undefined : 'Export the CSV first'} onClick={() => setConfirmOpen(true)}>
              Confirm bank payment
            </Button>
          )}
        </>
      }
    >
      {data.state !== 'Confirmed' && (
        <Banner className="mb-5">
          Payments are simulated. Exporting the CSV does not mark funds as paid; the batch is paid only after the simulated bank confirmation.
        </Banner>
      )}
      <InlineError error={exporter.error} />
      <Card className="p-5 sm:p-6">
        <p className="text-body-md text-on-surface-variant">Total payout</p>
        <p className="mt-1"><Money value={data.total} size="display-lg" /></p>
        <p className="mt-2 text-body-md text-on-surface-variant">
          {plural(data.instructions.length, 'payout instruction')} · {plural(data.entryCount, 'ledger entry', 'ledger entries')} · {data.state === 'Confirmed' ? 'Paid in ledger' : 'Reserved in ledger'}
        </p>
        <BatchStepper batch={data} />
      </Card>
      <Card className="mt-5 overflow-hidden">
        <div className="flex flex-wrap items-center justify-between gap-3 px-5 py-4">
          <h2 className="font-title text-title-lg text-on-surface">Payout instructions</h2>
          {canReadReports && (
            <span className="flex flex-wrap gap-4">
              <Link to={`/reports?type=batch-summary&batchId=${data.id}&currency=${data.currency}`} className="font-label text-label-md text-primary hover:underline">Batch summary report</Link>
              <Link to={`/reports?type=journal-register&batchId=${data.id}&currency=${data.currency}`} className="font-label text-label-md text-primary hover:underline">Journal lines of this batch</Link>
            </span>
          )}
        </div>
        <InstructionsTable instructions={data.instructions} />
      </Card>
      <ConfirmStatementDialog batch={data} open={confirmOpen} onClose={() => setConfirmOpen(false)} />
    </Page>
  );
}
