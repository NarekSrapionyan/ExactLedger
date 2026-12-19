import { useMutation, useQuery } from '@tanstack/react-query';
import { useEffect, useState } from 'react';
import { downloadReportExport } from '@/api/files';
import { exportFinancialReport } from '@/api/generated/endpoints/reports/reports';
import type { ReportFilter } from '@/api/generated/model';
import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { Icon } from '@/components/ui/Icon';
import { KeyValue, Mono } from '@/components/ui/Layout';
import { Skeleton } from '@/components/ui/Skeleton';
import { InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { copyText, saveTextFile } from '@/lib/download';
import { formatFullDateTime, todayUtc } from '@/lib/format';
import { newIdempotencyKey } from '@/lib/ids';
import { formatMoney } from '@/lib/money';
import type { ReportKind } from '@/lib/roles';
import { columnLabel } from './reportKinds';

interface ExportReportDialogProps {
  open: boolean;
  onClose: () => void;
  /** A report kind, or the account register. */
  kind: ReportKind | 'account-register';
  filter: ReportFilter;
}

/**
 * "Export report" (design 07). The backend stores an immutable CSV of the whole filtered report
 * (not just the visible page) with a SHA-256; download and copy use those exact bytes.
 */
export function ExportReportDialog({ open, onClose, kind, filter }: ExportReportDialogProps) {
  const { notify } = useToast();
  const [key, setKey] = useState(() => newIdempotencyKey(`export-${kind}`));
  const exporter = useMutation({ mutationFn: () => exportFinancialReport(kind, filter, { 'Idempotency-Key': key }) });
  const artifact = exporter.data;
  const csv = useQuery({ queryKey: ['report-export-csv', artifact?.id], queryFn: () => downloadReportExport(artifact?.id ?? ''), enabled: Boolean(artifact), staleTime: Infinity });
  const start = exporter.mutate;
  const fileName = `${kind.replace(/-/g, '_')}_${(filter.currency ?? 'all').toLowerCase()}_${todayUtc().replace(/-/g, '')}.csv`;

  useEffect(() => {
    if (open) start();
  }, [open, start]);

  const close = () => {
    exporter.reset();
    setKey(newIdempotencyKey(`export-${kind}`));
    onClose();
  };

  const copy = async () => {
    if (csv.data && (await copyText(csv.data))) notify('success', 'Copied to clipboard', `${fileName} is on your clipboard.`);
    else notify('error', 'Copy failed', 'Your browser did not allow clipboard access. Download the file instead.');
  };

  return (
    <Dialog
      open={open}
      onClose={close}
      title="Export report"
      footer={
        <>
          <Button variant="outline" icon="content_copy" disabled={!csv.data} onClick={() => void copy()}>Copy to clipboard</Button>
          <Button icon="download" disabled={!csv.data} loading={exporter.isPending || csv.isFetching} onClick={() => csv.data && saveTextFile(csv.data, fileName)}>Download CSV</Button>
        </>
      }
    >
      <div className="flex flex-col gap-4">
        <div className="flex items-start gap-3 rounded-md bg-surface-container-low p-4">
          <Icon name="description" size={24} className="text-primary" />
          <div className="min-w-0">
            <Mono className="block truncate text-on-surface">{fileName}</Mono>
            {artifact ? (
              <p className="mt-1 text-body-sm text-on-surface-variant tnum">{String(artifact.recordCount)} rows · Exact currency precision preserved</p>
            ) : (
              <Skeleton className="mt-2 h-3 w-40" />
            )}
          </div>
        </div>
        {artifact && (
          <dl className="grid gap-3 sm:grid-cols-2">
            <KeyValue label="Generated">{formatFullDateTime(artifact.generatedAtUtc)}</KeyValue>
            <KeyValue label="SHA-256"><Mono title={artifact.sha256}>{artifact.sha256.slice(0, 16)}…</Mono></KeyValue>
            {artifact.totals.map((total) => (
              <KeyValue key={total.currency} label={`${total.currency} totals`}>
                {Object.entries(total.amounts).map(([column, amount]) => `${columnLabel(column)} ${formatMoney(amount, total.currency)}`).join(' · ')}
              </KeyValue>
            ))}
          </dl>
        )}
        <p className="text-body-md text-on-surface-variant">
          {filter.currency
            ? `The file contains the ${filter.currency} ledger only. Other currencies are exported separately.`
            : 'Each currency keeps its own rows and totals; currencies are never combined.'}{' '}
          Exporting a report does not move money or change a clearing batch.
        </p>
        <InlineError error={exporter.error ?? csv.error} />
      </div>
    </Dialog>
  );
}
