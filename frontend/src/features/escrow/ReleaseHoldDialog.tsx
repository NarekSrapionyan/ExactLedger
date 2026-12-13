import { useQueryClient } from '@tanstack/react-query';
import { useReleaseEscrowHold } from '@/api/generated/endpoints/escrow/escrow';
import type { EscrowHoldResponse } from '@/api/generated/model';
import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { KeyValue } from '@/components/ui/Layout';
import { Money } from '@/components/ui/Money';
import { InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { PartyName } from '@/features/settlements/detail/PartyName';
import { formatMoneyValue } from '@/lib/money';

interface ReleaseHoldDialogProps {
  hold: EscrowHoldResponse | null;
  onClose: () => void;
}

/**
 * "Confirm escrow release" (design 05). A release is always full: Dr Escrow / Cr Payable for the
 * held amount. Repeating it returns the original result, so a retry is safe.
 */
export function ReleaseHoldDialog({ hold, onClose }: ReleaseHoldDialogProps) {
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const release = useReleaseEscrowHold();

  const close = () => {
    release.reset();
    onClose();
  };

  const confirm = async () => {
    if (!hold) return;
    try {
      const result = await release.mutateAsync({ id: hold.id });
      await queryClient.invalidateQueries();
      notify('success', 'Escrow released', `${formatMoneyValue(result.amount)} moved to the payee's available payable.`);
      close();
    } catch {
      // Shown inline below.
    }
  };

  return (
    <Dialog
      open={hold !== null}
      onClose={close}
      busy={release.isPending}
      title="Confirm escrow release"
      footer={
        hold && (
          <>
            <Button variant="outline" onClick={close} disabled={release.isPending}>Cancel</Button>
            <Button loading={release.isPending} onClick={() => void confirm()}>Confirm release ({formatMoneyValue(hold.held)})</Button>
          </>
        )
      }
    >
      {hold && (
        <div className="flex flex-col gap-4">
          <div className="rounded-md bg-surface-container-low p-4">
            <p className="font-label text-label-md text-on-surface-variant">Amount to release</p>
            <p className="mt-1"><Money value={hold.held} size="headline-md" /></p>
          </div>
          <dl>
            <KeyValue label="Destination">
              <PartyName partyId={hold.partyId} /> · Payable
            </KeyValue>
          </dl>
          <p className="text-body-md text-on-surface-variant">
            Releasing this hold moves {formatMoneyValue(hold.held)} into the payee&apos;s available payable balance. This action is recorded in the audit log.
          </p>
          <InlineError error={release.error} />
        </div>
      )}
    </Dialog>
  );
}
