import { useQueryClient } from '@tanstack/react-query';
import { useReleaseDueEscrowHolds } from '@/api/generated/endpoints/escrow/escrow';
import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { Banner } from '@/components/ui/Layout';
import { InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { plural } from '@/lib/format';

/**
 * Releases every hold that is due now across the ledger (POST /v1/escrow/releases, up to 500 per
 * run, oldest first). Ineligible holds are skipped and reported, and stay held.
 */
export function ReleaseDueDialog({ open, onClose }: { open: boolean; onClose: () => void }) {
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const run = useReleaseDueEscrowHolds();

  const close = () => {
    run.reset();
    onClose();
  };

  const confirm = async () => {
    try {
      const result = await run.mutateAsync();
      await queryClient.invalidateQueries();
      const skipped = result.skipped.length > 0 ? ` ${String(result.skipped.length)} skipped (${[...new Set(result.skipped.map((item) => item.code))].join(', ')}).` : '';
      notify(result.released.length > 0 ? 'success' : 'info', `${plural(result.released.length, 'escrow hold')} released`, `Holds that were not due stay held.${skipped}`);
      close();
    } catch {
      // Shown inline below.
    }
  };

  return (
    <Dialog
      open={open}
      onClose={close}
      busy={run.isPending}
      title="Release due escrow holds"
      footer={
        <>
          <Button variant="outline" onClick={close} disabled={run.isPending}>Cancel</Button>
          <Button loading={run.isPending} onClick={() => void confirm()}>Release due holds</Button>
        </>
      }
    >
      <div className="flex flex-col gap-4">
        <p className="text-body-md text-on-surface">
          Every hold whose hold period has ended is released in full into its payee&apos;s available payable, oldest first, up to 500 per run.
        </p>
        <Banner tone="info">Holds of refunded settlements and of inactive payees are skipped and stay held. Each release is recorded in the audit log.</Banner>
        <InlineError error={run.error} />
      </div>
    </Dialog>
  );
}
