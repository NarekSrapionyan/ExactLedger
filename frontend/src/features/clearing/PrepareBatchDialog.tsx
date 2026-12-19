import { useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { useNavigate } from 'react-router';
import { usePrepareClearingBatch } from '@/api/generated/endpoints/clearing/clearing';
import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { Field, Input, Select } from '@/components/ui/Field';
import { InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { todayUtc } from '@/lib/format';
import { CURRENCIES, type Currency } from '@/lib/money';

/**
 * Daily cut (BE-013): packages every unbatched payable movement of the currency up to the cut into
 * payout instructions and reserves them. Returns the existing batch for a repeated date/currency,
 * and nothing when there is nothing to package.
 */
export function PrepareBatchDialog({ open, onClose }: { open: boolean; onClose: () => void }) {
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const prepare = usePrepareClearingBatch();
  const [businessDate, setBusinessDate] = useState(todayUtc());
  const [currency, setCurrency] = useState<Currency>('USD');

  const close = () => {
    prepare.reset();
    onClose();
  };

  const submit = async () => {
    try {
      const batch = await prepare.mutateAsync({ data: { businessDate, currency } });
      await queryClient.invalidateQueries();
      if (!batch) {
        notify('info', 'Nothing to package', `There are no unbatched ${currency} payable movements for ${businessDate}.`);
        close();
        return;
      }
      notify('success', 'Batch prepared', 'Payout instructions are reserved. Export the CSV next.');
      close();
      void navigate(`/clearing/${batch.id}`);
    } catch {
      // Shown inline below.
    }
  };

  return (
    <Dialog
      open={open}
      onClose={close}
      busy={prepare.isPending}
      title="Prepare clearing batch"
      description="Packages the unbatched payable movements of one currency into payout instructions."
      footer={
        <>
          <Button variant="outline" onClick={close} disabled={prepare.isPending}>Cancel</Button>
          <Button loading={prepare.isPending} onClick={() => void submit()} disabled={!/^\d{4}-\d{2}-\d{2}$/.test(businessDate)}>Prepare batch</Button>
        </>
      }
    >
      <div className="grid gap-4 sm:grid-cols-2">
        <Field label="Business date (UTC)">
          {({ id }) => <Input id={id} type="date" value={businessDate} max={todayUtc()} onChange={(event) => setBusinessDate(event.target.value)} />}
        </Field>
        <Field label="Currency">
          {({ id }) => (
            <Select id={id} value={currency} onChange={(event) => setCurrency(event.target.value as Currency)}>
              {CURRENCIES.map((value) => <option key={value} value={value}>{value}</option>)}
            </Select>
          )}
        </Field>
      </div>
      <p className="mt-4 text-body-md text-on-surface-variant">Only one unconfirmed batch can exist per currency. Confirm the previous batch before preparing the next.</p>
      <div className="mt-4"><InlineError error={prepare.error} /></div>
    </Dialog>
  );
}
