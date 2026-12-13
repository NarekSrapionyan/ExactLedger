import { Controller, useFieldArray, useFormContext, useWatch } from 'react-hook-form';
import { useGetV1DeductionTypes, useGetV1Regions } from '@/api/generated/endpoints/configuration/configuration';
import { FormInput, FormSection, FormSelect, FormTextarea } from '@/components/form/FormFields';
import { Button, IconButton } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Switch } from '@/components/ui/Layout';
import { CURRENCIES } from '@/lib/money';
import { accountsOfType, useCurrencyAccounts } from '../useAccounts';
import { exactBoundaryHint, ROUNDING_MODES } from '../validation';
import { emptyRuleFixture, type RuleForm } from './ruleForm';

/** All fields of a regional rule version, including its worked examples. */
export function RuleFields({ locked }: { locked: boolean }) {
  const { control } = useFormContext<RuleForm>();
  const currency = useWatch({ control, name: 'currency' });
  const [effectiveFrom, effectiveFromExact, effectiveTo, effectiveToExact] = useWatch({ control, name: ['effectiveFrom', 'effectiveFromExact', 'effectiveTo', 'effectiveToExact'] });
  const regions = useGetV1Regions();
  const types = useGetV1DeductionTypes();
  const accounts = useCurrencyAccounts(currency);
  const payable = accountsOfType(accounts.data, 'Payable');
  const { fields, append, remove } = useFieldArray({ control, name: 'fixtures' });

  return (
    <>
      <Card className="flex flex-col gap-6 p-5 sm:p-6">
        <FormSection title="Rule" description="A gross-based deduction for trades in one region, currency and period.">
          <div className="grid gap-4 sm:grid-cols-2">
            <FormSelect<RuleForm> name="regionCode" label="Region">
              <option value="">Choose a region</option>
              {regions.data?.map((region) => <option key={region.code} value={region.code}>{region.code} · {region.name}</option>)}
            </FormSelect>
            <FormSelect<RuleForm> name="deductionTypeCode" label="Deduction type">
              <option value="">Choose a deduction type</option>
              {types.data?.map((type) => <option key={type.code} value={type.code}>{type.code} · {type.name}</option>)}
            </FormSelect>
            {locked ? (
              <FormInput<RuleForm> name="currency" label="Currency" readOnly />
            ) : (
              <FormSelect<RuleForm> name="currency" label="Currency">
                {CURRENCIES.map((value) => <option key={value} value={value}>{value}</option>)}
              </FormSelect>
            )}
            <FormInput<RuleForm> name="version" label="Version" readOnly />
            <FormInput<RuleForm> name="ratePercent" label="Rate (% of gross)" inputMode="decimal" />
            <FormInput<RuleForm> name="sequence" label="Sequence (1–1000)" inputMode="numeric" hint="Order among the region's rules." />
            <FormSelect<RuleForm> name="roundingMode" label="Rounding">
              {ROUNDING_MODES.map((mode) => <option key={mode.value} value={mode.value}>{mode.label}</option>)}
            </FormSelect>
            <FormSelect<RuleForm> name="beneficiaryAccountId" label="Beneficiary account" disabled={accounts.isPending}>
              <option value="">{accounts.isPending ? 'Loading accounts…' : `Choose a ${currency} payable account`}</option>
              {payable.map((account) => <option key={account.id} value={account.id}>{account.code}</option>)}
            </FormSelect>
          </div>
          <FormInput<RuleForm> name="ruleId" label="Stable rule ID" readOnly inputClassName="font-mono text-mono-md" />
        </FormSection>
        <FormSection title="Validity" description="Half-open UTC interval. Published rules of a region may not overlap.">
          <div className="grid gap-4 sm:grid-cols-2">
            <FormInput<RuleForm> name="effectiveFrom" label="Effective from (UTC)" type="datetime-local" step={1} hint={exactBoundaryHint(effectiveFrom, effectiveFromExact)} />
            <FormInput<RuleForm> name="effectiveTo" label="Effective to (UTC, excluded)" type="datetime-local" step={1} hint={exactBoundaryHint(effectiveTo, effectiveToExact)} />
          </div>
          <FormTextarea<RuleForm> name="sourceNote" label="Source or assumption" maxLength={2000} />
          <Controller control={control} name="isSynthetic" render={({ field }) => <Switch checked={field.value} onChange={field.onChange} label="Synthetic data" description="Teaching values, not a legal rate." />} />
        </FormSection>
      </Card>
      <Card className="flex flex-col gap-4 p-5 sm:p-6">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div>
            <h2 className="font-title text-title-md text-on-surface">Worked examples</h2>
            <p className="mt-0.5 text-body-md text-on-surface-variant">A gross and the deduction you expect, in {currency}.</p>
          </div>
          <Button variant="outline" size="sm" icon="add" disabled={fields.length >= 100} onClick={() => append(emptyRuleFixture(currency))}>Add example</Button>
        </div>
        {fields.map((field, index) => (
          <div key={field.id} className="grid items-start gap-3 rounded-md border border-outline-variant p-4 sm:grid-cols-[1fr_160px_160px_auto]">
            <FormInput<RuleForm> name={`fixtures.${index}.note`} label={`Example ${index + 1}`} />
            <FormInput<RuleForm> name={`fixtures.${index}.gross`} label="Gross" inputMode="decimal" />
            <FormInput<RuleForm> name={`fixtures.${index}.expectedDeduction`} label="Expected deduction" inputMode="decimal" />
            <IconButton icon="delete" label={`Remove example ${index + 1}`} disabled={fields.length <= 1} onClick={() => remove(index)} className="sm:mt-7" />
          </div>
        ))}
      </Card>
    </>
  );
}
