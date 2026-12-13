import { useState } from 'react';
import type { FullSettlementResponse, RefundResponse } from '@/api/generated/model';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Icon } from '@/components/ui/Icon';
import { KeyValue, Mono } from '@/components/ui/Layout';
import { Skeleton } from '@/components/ui/Skeleton';
import { usePermission } from '@/features/auth/authContext';
import { formatFullDateTime } from '@/lib/format';
import { formatMoneyValue } from '@/lib/money';
import { RefundDialog } from './RefundDialog';

interface RefundCardProps {
  settlement: FullSettlementResponse;
  refund: RefundResponse | undefined;
  refundLoading: boolean;
}

/**
 * Full refund (design 04, BE-012.2). Only the owning Integrator may request it, for exactly the
 * gross, before the settlement is in a clearing batch and before any escrow hold is released.
 */
export function RefundCard({ settlement, refund, refundLoading }: RefundCardProps) {
  const canRefund = usePermission('submitTradeOrRefund');
  const [open, setOpen] = useState(false);
  const gross = formatMoneyValue(settlement.input.gross);

  return (
    <Card className="p-5">
      <p className="font-label text-label-md text-on-surface-variant">Integrator action</p>
      <h2 className="font-title text-title-lg text-on-surface">Full refund</h2>
      {refundLoading ? (
        <Skeleton className="mt-3 h-12 w-full" />
      ) : refund ? (
        <div className="mt-3 rounded-md border border-success bg-success-container p-3 text-on-success-container">
          <p className="flex items-center gap-2 font-label text-label-lg"><Icon name="check_circle" size={18} />Full refund posted</p>
          <dl className="mt-2 flex flex-col gap-2">
            <KeyValue label="Amount">{formatMoneyValue(refund.amount)}</KeyValue>
            <KeyValue label="Refunded">{formatFullDateTime(refund.refundedAtUtc)}</KeyValue>
            <KeyValue label="Reversal journal"><Mono className="break-all">{refund.journalEntryId}</Mono></KeyValue>
            {refund.reason && <KeyValue label="Reason">{refund.reason}</KeyValue>}
          </dl>
        </div>
      ) : canRefund ? (
        <>
          <p className="mt-2 text-body-md text-on-surface-variant">
            Supports full refund of {gross} only, while the settlement is not in a clearing batch and no escrow hold has been released.
          </p>
          <Button variant="danger" fullWidth className="mt-4" onClick={() => setOpen(true)}>
            Request full refund ({gross})
          </Button>
          <RefundDialog open={open} onClose={() => setOpen(false)} settlement={settlement} />
        </>
      ) : (
        <div className="mt-2 flex flex-col gap-2 text-body-md text-on-surface-variant">
          <p>Refunds are requested by the integrator that submitted the trade. No refund has been posted for this settlement.</p>
          <Badge tone="neutral" icon="lock" className="self-start">Integrator only</Badge>
        </div>
      )}
    </Card>
  );
}
