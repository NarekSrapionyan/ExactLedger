import { zodResolver } from '@hookform/resolvers/zod';
import { useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { useForm } from 'react-hook-form';
import { z } from 'zod';
import { toApiError } from '@/api/errors';
import { useRefundSettlement } from '@/api/generated/endpoints/settlements/settlements';
import type { FullSettlementResponse } from '@/api/generated/model';
import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { Field, Textarea } from '@/components/ui/Field';
import { Banner, Mono } from '@/components/ui/Layout';
import { Money } from '@/components/ui/Money';
import { InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { newIdempotencyKey } from '@/lib/ids';
import { formatMoneyValue } from '@/lib/money';
import { settlementReference } from '../reference';

// Backend rule (refunds.md): a trimmed reason of 1–500 plain-text characters is required.
const schema = z.object({
  reason: z
    .string()
    .trim()
    .min(1, 'Enter a reason before submitting.')
    .max(500, 'Reasons are at most 500 characters.')
    // backend-acceptance.md: 1–500 characters without control characters (line breaks included).
    .refine((value) => !/\p{Cc}/u.test(value), 'Use one line of plain text without line breaks.'),
});

/** Codes that mean the refund is no longer possible (refunds.md eligibility table). */
const BLOCKED: Readonly<Record<string, string>> = {
  SETTLEMENT_IN_BATCH: 'This settlement already belongs to a clearing batch.',
  HOLD_ALREADY_RELEASED: 'An escrow hold of this settlement has been released.',
  REFUND_ALREADY_EXISTS: 'This settlement has already been refunded.',
};

interface RefundDialogProps {
  open: boolean;
  onClose: () => void;
  settlement: FullSettlementResponse;
}

/** "Review full refund": the amount is always the original gross; only the reason is entered. */
export function RefundDialog({ open, onClose, settlement }: RefundDialogProps) {
  const queryClient = useQueryClient();
  const { notify } = useToast();
  // One key per review: a retry after a network error is answered with the original result.
  const [key, setKey] = useState(() => newIdempotencyKey('refund'));
  const refund = useRefundSettlement();
  const { register, handleSubmit, formState, reset } = useForm<z.infer<typeof schema>>({ resolver: zodResolver(schema), defaultValues: { reason: '' } });
  const problem = refund.error ? toApiError(refund.error) : null;
  const blocked = problem ? BLOCKED[problem.code] : undefined;

  const close = () => {
    refund.reset();
    reset();
    setKey(newIdempotencyKey('refund'));
    onClose();
  };

  const submit = handleSubmit(async ({ reason }) => {
    await refund.mutateAsync({ id: settlement.id, data: { amount: settlement.input.gross, reason }, headers: { 'Idempotency-Key': key } });
    await queryClient.invalidateQueries();
    notify('success', 'Full refund posted', `${formatMoneyValue(settlement.input.gross)} reversed for ${settlementReference({ id: settlement.id, tradeId: settlement.input.tradeId })}.`);
    close();
  });

  return (
    <Dialog
      open={open}
      onClose={close}
      busy={refund.isPending}
      title="Review full refund"
      footer={
        <>
          <Button variant="outline" onClick={close} disabled={refund.isPending}>Cancel</Button>
          {!blocked && (
            <Button variant="danger" loading={refund.isPending} onClick={() => void submit().catch(() => undefined)}>
              Confirm full refund of {formatMoneyValue(settlement.input.gross)}
            </Button>
          )}
        </>
      }
    >
      <div className="flex flex-col gap-4">
        <div className="rounded-md bg-surface-container-low p-4">
          <p className="font-label text-label-md text-on-surface-variant">Refund amount (full)</p>
          <p className="mt-1"><Money value={settlement.input.gross} size="headline-md" /></p>
          <Mono className="mt-1 block text-on-surface-variant">{settlementReference({ id: settlement.id, tradeId: settlement.input.tradeId })}</Mono>
        </div>
        {blocked ? (
          <Banner tone="error" title="Refund blocked">{blocked}</Banner>
        ) : (
          <>
            <Field label="Reason (required)" error={formState.errors.reason?.message} hint="Stored with the refund and shown to auditors.">
              {({ id, describedBy, invalid }) => <Textarea id={id} aria-describedby={describedBy} invalid={invalid} maxLength={500} {...register('reason')} />}
            </Field>
            <p className="text-body-md text-on-surface-variant">Every original line is reversed exactly, including fees and commission. Escrow holds of this settlement can no longer be released.</p>
            {problem && <InlineError error={refund.error} />}
          </>
        )}
      </div>
    </Dialog>
  );
}
