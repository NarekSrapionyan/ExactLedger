import { zodResolver } from '@hookform/resolvers/zod';
import { useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { Controller, useForm } from 'react-hook-form';
import { z } from 'zod';
import { useRegisterParty } from '@/api/generated/endpoints/configuration/configuration';
import type { RegisteredPartyResponse } from '@/api/generated/model';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Field, Input } from '@/components/ui/Field';
import { Link } from 'react-router';
import { IdValue } from '@/components/ui/CopyButton';
import { Banner, Switch } from '@/components/ui/Layout';
import { InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { newGuid } from '@/lib/ids';
import { AccountList } from './AccountList';

// Backend rule (backend-acceptance.md): trimmed, non-empty, ≤ 200 characters, no control characters.
const schema = z.object({
  name: z
    .string()
    .trim()
    .min(1, 'Enter the participant’s legal name.')
    .max(200, 'Names are at most 200 characters.')
    .refine((value) => !/\p{Cc}/u.test(value), 'Use plain text without control characters.'),
  payoutEligible: z.boolean(),
});
type RegisterForm = z.infer<typeof schema>;

/**
 * Participant registration (design 08). Creates the party and one payable and one escrow account
 * per currency in one transaction. It does not create a sign-in login. The ID is generated once per
 * form so a retry after a network error returns the same participant instead of a duplicate.
 */
export function RegisterParticipantCard() {
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const [id, setId] = useState(newGuid);
  const [registered, setRegistered] = useState<RegisteredPartyResponse | null>(null);
  const register = useRegisterParty();
  const form = useForm<RegisterForm>({ resolver: zodResolver(schema), defaultValues: { name: '', payoutEligible: true } });

  const submit = form.handleSubmit(async (values) => {
    try {
      const party = await register.mutateAsync({ data: { id, name: values.name, payoutEligible: values.payoutEligible } });
      await queryClient.invalidateQueries();
      setRegistered(party);
      notify('success', 'Participant registered', `${party.name} now has payable and escrow accounts in every currency.`);
      form.reset();
      setId(newGuid());
    } catch {
      // Shown inline below.
    }
  });

  return (
    <Card className="p-5 sm:p-6">
      <div className="flex items-start justify-between gap-3">
        <div>
          <h2 className="font-title text-title-lg text-on-surface">Participant registration</h2>
          <p className="mt-1 text-body-md text-on-surface-variant">Registers a marketplace participant and its ledger account mapping. Does not create a sign-in login.</p>
        </div>
        <Badge>Admin role</Badge>
      </div>
      <form className="mt-5 flex flex-col gap-4" onSubmit={(event) => void submit(event)} noValidate>
        <Field label="Participant legal name" error={form.formState.errors.name?.message}>
          {({ id: fieldId, describedBy, invalid }) => <Input id={fieldId} aria-describedby={describedBy} invalid={invalid} maxLength={200} {...form.register('name')} />}
        </Field>
        <Controller
          control={form.control}
          name="payoutEligible"
          render={({ field }) => (
            <Switch
              checked={field.value}
              onChange={field.onChange}
              label="Payout eligibility"
              description={field.value ? 'Included in clearing payouts (sellers, affiliates).' : 'Liabilities are not paid out by clearing (e.g. processors).'}
            />
          )}
        />
        <InlineError error={register.error} />
        <div className="flex justify-end">
          <Button type="submit" loading={register.isPending}>Register participant</Button>
        </div>
      </form>
      {registered && (
        <div className="mt-5 flex flex-col gap-3">
          <Banner tone="success" title={`${registered.name} registered`}>
            <span className="flex flex-wrap items-center gap-1">Party ID <IdValue value={registered.id} /></span>
            <Link to={`/admin/participants/${registered.id}`} className="mt-1 inline-block font-label text-label-md text-primary hover:underline">Open participant</Link>
          </Banner>
          <AccountList partyId={registered.id} />
        </div>
      )}
    </Card>
  );
}
