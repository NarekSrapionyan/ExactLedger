import { useFieldArray, useFormContext, useWatch } from 'react-hook-form';
import { FormInput, FormSelect } from '@/components/form/FormFields';
import { Button, IconButton } from '@/components/ui/Button';
import type { TradeForm } from './tradeForm';

const KINDS = [
  { value: 'Remainder', label: 'Remainder (seller)' },
  { value: 'Affiliate', label: 'Affiliate (% of gross)' },
  { value: 'Weight', label: 'Weighted pool share' },
] as const;

/**
 * Beneficiaries: affiliates take a percentage of the gross; what remains after fees and
 * affiliates goes to one remainder beneficiary or is split between weighted shares
 * (largest remainder, exact to the minor unit).
 */
export function BeneficiaryFields() {
  const { control, formState } = useFormContext<TradeForm>();
  const { fields, append, remove } = useFieldArray({ control, name: 'beneficiaries' });
  const lines = useWatch({ control, name: 'beneficiaries' });
  const shapeError = formState.errors.beneficiaries?.root?.message ?? formState.errors.beneficiaries?.message;

  return (
    <div className="flex flex-col gap-4">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <h2 className="font-title text-title-md text-on-surface">Beneficiaries</h2>
          <p className="mt-0.5 text-body-md text-on-surface-variant">Party IDs come from participant registration. Escrow is held from pool shares by the profile.</p>
        </div>
        <Button variant="outline" size="sm" icon="add" onClick={() => append({ lineId: `line-${fields.length + 1}`, partyId: '', kind: 'Affiliate', weight: '', ratePercent: '' })}>
          Add beneficiary
        </Button>
      </div>
      {shapeError && <p role="alert" className="text-body-sm text-error">{shapeError}</p>}
      {fields.map((field, index) => {
        const kind = lines[index]?.kind ?? 'Remainder';
        return (
          <div key={field.id} className="flex flex-col gap-3 rounded-md border border-outline-variant p-4">
            <div className="grid items-start gap-3 sm:grid-cols-[160px_1fr]">
              <FormInput<TradeForm> name={`beneficiaries.${index}.lineId`} label="Line ID" inputClassName="font-mono" />
              <FormInput<TradeForm> name={`beneficiaries.${index}.partyId`} label="Party ID" inputClassName="font-mono text-mono-md" placeholder="00000000-0000-0000-0000-000000000000" />
            </div>
            <div className="flex flex-wrap items-start gap-3">
              <FormSelect<TradeForm> name={`beneficiaries.${index}.kind`} label="Share" className="w-full sm:w-60">
                {KINDS.map((option) => <option key={option.value} value={option.value}>{option.label}</option>)}
              </FormSelect>
              {kind === 'Affiliate' && <FormInput<TradeForm> name={`beneficiaries.${index}.ratePercent`} label="Rate (% of gross)" inputMode="decimal" className="w-full sm:w-40" />}
              {kind === 'Weight' && <FormInput<TradeForm> name={`beneficiaries.${index}.weight`} label="Weight" inputMode="numeric" className="w-full sm:w-40" />}
              <IconButton icon="delete" label={`Remove beneficiary ${index + 1}`} disabled={fields.length <= 1} onClick={() => remove(index)} className="ml-auto sm:mt-7" />
            </div>
          </div>
        );
      })}
    </div>
  );
}
