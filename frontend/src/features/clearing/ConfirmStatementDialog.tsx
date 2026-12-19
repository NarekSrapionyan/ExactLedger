import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useEffect } from 'react';
import { simulateStatement } from '@/api/files';
import { useConfirmClearingBatch } from '@/api/generated/endpoints/clearing/clearing';
import type { ClearingBatchResponse } from '@/api/generated/model';
import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { Banner, KeyValue } from '@/components/ui/Layout';
import { Money } from '@/components/ui/Money';
import { Skeleton } from '@/components/ui/Skeleton';
import { InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { parseCsv } from '@/lib/csv';
import { formatMoneyValue } from '@/lib/money';
import { batchLabel } from './batchState';

interface ConfirmStatementDialogProps {
  batch: ClearingBatchResponse;
  open: boolean;
  onClose: () => void;
}

/**
 * "Simulated bank confirmation" (design 06). The backend generates a synthetic statement for the
 * exported batch; confirming posts it back, which marks every instruction paid in the ledger.
 * No real bank transfer is executed.
 */
export function ConfirmStatementDialog({ batch, open, onClose }: ConfirmStatementDialogProps) {
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const statement = useMutation({ mutationFn: () => simulateStatement(batch.id) });
  const confirm = useConfirmClearingBatch();
  const generate = statement.mutate;

  useEffect(() => {
    if (open) generate();
  }, [open, generate]);

  const close = () => {
    statement.reset();
    confirm.reset();
    onClose();
  };

  const submit = async () => {
    if (!statement.data) return;
    try {
      await confirm.mutateAsync({ id: batch.id, data: statement.data });
      await queryClient.invalidateQueries();
      notify('success', 'Batch confirmed', `${formatMoneyValue(batch.total)} marked paid in the ledger. No real transfer was executed.`);
      close();
    } catch {
      // Shown inline below.
    }
  };

  const rows = statement.data ? parseCsv(statement.data) : [];
  return (
    <Dialog
      open={open}
      onClose={close}
      busy={confirm.isPending}
      title="Confirm bank payment"
      footer={
        <>
          <Button variant="outline" onClick={close} disabled={confirm.isPending}>Cancel</Button>
          <Button loading={confirm.isPending} disabled={!statement.data} onClick={() => void submit()}>Confirm simulated bank statement</Button>
        </>
      }
    >
      <div className="flex flex-col gap-4">
        <dl className="grid gap-4 rounded-md bg-surface-container-low p-4 sm:grid-cols-2">
          <KeyValue label="Clearing batch"><span className="font-mono text-mono-md">{batchLabel(batch)}</span></KeyValue>
          <KeyValue label="Total confirmed payout"><Money value={batch.total} /></KeyValue>
          <KeyValue label="Simulated statement">
            {statement.isPending ? <Skeleton className="h-4 w-32" /> : `${Math.max(rows.length - 1, 0)} statement lines (synthetic)`}
          </KeyValue>
        </dl>
        <Banner tone="warning">This marks the batch as paid in the ledger. No real bank transfer is executed.</Banner>
        <InlineError error={statement.error ?? confirm.error} />
      </div>
    </Dialog>
  );
}
