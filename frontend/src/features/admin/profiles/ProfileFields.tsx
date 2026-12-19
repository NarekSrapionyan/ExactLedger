import { Controller, useFormContext, useWatch } from 'react-hook-form';
import { FormInput, FormSection, FormSelect, FormTextarea } from '@/components/form/FormFields';
import { Switch } from '@/components/ui/Layout';
import { CURRENCIES, exampleAmount, isCurrency } from '@/lib/money';
import { accountsOfType, useCurrencyAccounts } from '../useAccounts';
import { exactBoundaryHint, ROUNDING_MODES } from '../validation';
import type { ProfileForm } from './profileForm';

/** Identity, rates, rounding, escrow, accounts and validity of a fee profile version. */
export function ProfileFields({ locked }: { locked: boolean }) {
  const { control } = useFormContext<ProfileForm>();
  const currency = useWatch({ control, name: 'currency' });
  const [effectiveFrom, effectiveFromExact, effectiveTo, effectiveToExact] = useWatch({ control, name: ['effectiveFrom', 'effectiveFromExact', 'effectiveTo', 'effectiveToExact'] });
  const accounts = useCurrencyAccounts(currency);
  const placeholder = isCurrency(currency) ? exampleAmount(currency) : '';
  const revenue = accountsOfType(accounts.data, 'Revenue');
  const payable = accountsOfType(accounts.data, 'Payable');

  return (
    <>
      <FormSection title="Identity" description={locked ? 'A version keeps the stable profile ID, client, code and currency of the profile it continues.' : 'Trades select the profile by client, corporate code and currency.'}>
        <div className="grid gap-4 sm:grid-cols-2">
          <FormInput<ProfileForm> name="corporateCode" label="Corporate code" inputClassName="font-mono" readOnly={locked} placeholder="WORKED-USD" />
          <FormInput<ProfileForm> name="clientId" label="Client ID" readOnly={locked} placeholder="demo-client-1" />
          {locked ? (
            <FormInput<ProfileForm> name="currency" label="Currency" readOnly />
          ) : (
            <FormSelect<ProfileForm> name="currency" label="Currency">
              {CURRENCIES.map((value) => <option key={value} value={value}>{value}</option>)}
            </FormSelect>
          )}
          <FormInput<ProfileForm> name="version" label="Version" readOnly inputMode="numeric" />
        </div>
        <FormInput<ProfileForm> name="profileId" label="Stable profile ID" readOnly inputClassName="font-mono text-mono-md" hint="Integrators send this ID with each trade." />
      </FormSection>

      <FormSection title="Fees" description="Rates are percentages of the gross (up to 6 decimals). The processor fee is seller-borne.">
        <div className="grid gap-4 sm:grid-cols-3">
          <FormInput<ProfileForm> name="commissionPercent" label="Platform commission (%)" inputMode="decimal" />
          <FormInput<ProfileForm> name="processorPercent" label="Processor fee (%)" inputMode="decimal" />
          <FormInput<ProfileForm> name="processorFixed" label={`Processor fixed (${currency})`} inputMode="decimal" placeholder={placeholder} />
          <FormInput<ProfileForm> name="processorFloor" label={`Processor floor (${currency})`} inputMode="decimal" hint="Optional" />
          <FormInput<ProfileForm> name="processorCap" label={`Processor cap (${currency})`} inputMode="decimal" hint="Optional" />
          <FormSelect<ProfileForm> name="roundingMode" label="Rounding">
            {ROUNDING_MODES.map((mode) => <option key={mode.value} value={mode.value}>{mode.label}</option>)}
          </FormSelect>
        </div>
      </FormSection>

      <FormSection title="Escrow" description="Part of each beneficiary's share held for the hold period. Zero days means no escrow.">
        <div className="grid gap-4 sm:grid-cols-2">
          <FormInput<ProfileForm> name="escrowPercent" label="Escrow (% of share)" inputMode="decimal" />
          <FormInput<ProfileForm> name="holdDays" label="Hold days (0–30)" inputMode="numeric" />
        </div>
      </FormSection>

      <FormSection title="Ledger accounts" description={`${currency} accounts the commission (Revenue) and processor fee (Payable) are booked to.`}>
        <div className="grid gap-4 sm:grid-cols-2">
          <FormSelect<ProfileForm> name="commissionAccountId" label="Commission account" disabled={accounts.isPending}>
            <option value="">{accounts.isPending ? 'Loading accounts…' : 'Choose a revenue account'}</option>
            {revenue.map((account) => <option key={account.id} value={account.id}>{account.code}</option>)}
          </FormSelect>
          <FormSelect<ProfileForm> name="processorAccountId" label="Processor account" disabled={accounts.isPending}>
            <option value="">{accounts.isPending ? 'Loading accounts…' : 'Choose a payable account'}</option>
            {payable.map((account) => <option key={account.id} value={account.id}>{account.code}</option>)}
          </FormSelect>
        </div>
      </FormSection>

      <FormSection title="Validity" description="A half-open UTC interval: from is included, to is excluded. A new version starts where the previous one ends.">
        <div className="grid gap-4 sm:grid-cols-2">
          <FormInput<ProfileForm> name="effectiveFrom" label="Effective from (UTC)" type="datetime-local" step={1} hint={exactBoundaryHint(effectiveFrom, effectiveFromExact)} />
          <FormInput<ProfileForm> name="effectiveTo" label="Effective to (UTC, excluded)" type="datetime-local" step={1} hint={exactBoundaryHint(effectiveTo, effectiveToExact)} />
        </div>
        <FormTextarea<ProfileForm> name="sourceNote" label="Source or assumption" maxLength={2000} hint="Where these values come from. Required for audit." />
        <Controller control={control} name="isSynthetic" render={({ field }) => <Switch checked={field.value} onChange={field.onChange} label="Synthetic data" description="Teaching values, not a real fee schedule." />} />
      </FormSection>
    </>
  );
}
