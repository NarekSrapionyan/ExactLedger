import { useFieldArray, useFormContext, useWatch } from 'react-hook-form';
import { FormInput } from '@/components/form/FormFields';
import { Button, IconButton } from '@/components/ui/Button';
import { emptyFixture, type ProfileForm } from './profileForm';

/**
 * Worked examples (1–100). Each states a gross and a beneficiary share before escrow with the
 * commission, processor fee, escrow and payable you expect; the backend checks them on validate
 * and publish, so a wrong rate cannot be published.
 */
export function ProfileFixtures() {
  const { control, formState } = useFormContext<ProfileForm>();
  const currency = useWatch({ control, name: 'currency' });
  const { fields, append, remove } = useFieldArray({ control, name: 'fixtures' });
  const rootError = formState.errors.fixtures?.root?.message ?? formState.errors.fixtures?.message;

  return (
    <div className="flex flex-col gap-4">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <h2 className="font-title text-title-md text-on-surface">Worked examples</h2>
          <p className="mt-0.5 text-body-md text-on-surface-variant">Expected results are entered independently, in {currency}, with exact decimals.</p>
        </div>
        <Button variant="outline" size="sm" icon="add" disabled={fields.length >= 100} onClick={() => append(emptyFixture(currency))}>Add example</Button>
      </div>
      {rootError && <p className="text-body-sm text-error">{rootError}</p>}
      {fields.map((field, index) => (
        <div key={field.id} className="rounded-md border border-outline-variant p-4">
          <div className="flex items-start gap-3">
            <FormInput<ProfileForm> name={`fixtures.${index}.note`} label={`Example ${index + 1}`} placeholder="Synthetic USD 250.00 example" className="flex-1" />
            <IconButton icon="delete" label={`Remove example ${index + 1}`} disabled={fields.length <= 1} onClick={() => remove(index)} className="mt-7" />
          </div>
          <div className="mt-3 grid gap-3 sm:grid-cols-3">
            <FormInput<ProfileForm> name={`fixtures.${index}.gross`} label="Gross" inputMode="decimal" />
            <FormInput<ProfileForm> name={`fixtures.${index}.share`} label="Share before escrow" inputMode="decimal" />
            <FormInput<ProfileForm> name={`fixtures.${index}.expectedCommission`} label="Expected commission" inputMode="decimal" />
            <FormInput<ProfileForm> name={`fixtures.${index}.expectedProcessor`} label="Expected processor fee" inputMode="decimal" />
            <FormInput<ProfileForm> name={`fixtures.${index}.expectedEscrow`} label="Expected escrow" inputMode="decimal" />
            <FormInput<ProfileForm> name={`fixtures.${index}.expectedPayable`} label="Expected payable" inputMode="decimal" />
          </div>
        </div>
      ))}
    </div>
  );
}
