import { zodResolver } from '@hookform/resolvers/zod';
import { useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { FormProvider, useForm, useWatch } from 'react-hook-form';
import { useNavigate } from 'react-router';
import { useSubmitSettlement } from '@/api/generated/endpoints/settlements/settlements';
import { FormInput, FormSection, FormSelect } from '@/components/form/FormFields';
import { Page } from '@/components/shell/Page';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Banner } from '@/components/ui/Layout';
import { InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { useIdentity } from '@/features/auth/authContext';
import { newIdempotencyKey } from '@/lib/ids';
import { CURRENCIES, exampleAmount, formatMoneyValue, isCurrency } from '@/lib/money';
import { BeneficiaryFields } from './BeneficiaryFields';
import { generateTradeId, loadTradeTerms, newTradeForm, saveTradeTerms, toTradeRequest, tradeSchema, type TradeForm } from './tradeForm';

function HintAction({ onClick, children }: { onClick: () => void; children: string }) {
  return (
    <button type="button" onClick={onClick} className="font-label text-primary hover:underline">
      {children}
    </button>
  );
}

/**
 * Submit a captured trade (Integrator; not in the designs, built from the form patterns). The
 * backend calculates every amount; the client binding comes from the signed-in identity.
 */
export function NewSettlementPage() {
  const identity = useIdentity();
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const clientId = identity.clientId ?? identity.username;
  // One key per trade entry: a retry after a network error returns the original settlement.
  const [key] = useState(() => newIdempotencyKey('trade'));
  const [lastTerms] = useState(() => loadTradeTerms(clientId));
  const submit = useSubmitSettlement();
  const form = useForm<TradeForm>({ resolver: zodResolver(tradeSchema), defaultValues: newTradeForm(lastTerms), mode: 'onTouched' });
  const currency = useWatch({ control: form.control, name: 'currency' });

  const onSubmit = form.handleSubmit(async (values) => {
    try {
      const settlement = await submit.mutateAsync({ data: toTradeRequest(values), headers: { 'Idempotency-Key': key } });
      saveTradeTerms(clientId, values);
      await queryClient.invalidateQueries();
      notify('success', 'Settlement posted', `${formatMoneyValue(settlement.input.gross)} distributed exactly. Journal ${settlement.journalEntryId.slice(0, 8)}.`);
      void navigate(`/settlements/${settlement.id}`, { replace: true });
    } catch {
      // Shown inline below.
    }
  });

  const set = (name: 'tradeId' | 'occurredAt', value: string) => form.setValue(name, value, { shouldValidate: true, shouldDirty: true });

  return (
    <Page title="New settlement" breadcrumbs={[{ label: 'Settlements', to: '/settlements' }, { label: 'New settlement' }]} narrow>
      <FormProvider {...form}>
        <form onSubmit={(event) => void onSubmit(event)} noValidate className="flex flex-col gap-5">
          {lastTerms && (
            <Banner title="Prefilled from your last trade">
              <p className="mt-1">Fee profile {lastTerms.corporateCode}, region {lastTerms.regionCode} and currency {lastTerms.currency}. Change them if this trade uses different terms.</p>
            </Banner>
          )}
          <Card className="flex flex-col gap-6 p-5 sm:p-6">
            <FormSection title="Trade" description="The captured marketplace payment. The trade ID must be unique for your client.">
              <div className="grid gap-4 sm:grid-cols-2">
                <FormInput<TradeForm>
                  name="tradeId"
                  label="Trade ID"
                  placeholder="T-1001"
                  inputClassName="font-mono"
                  hint={<>Your order number, or <HintAction onClick={() => set('tradeId', generateTradeId())}>generate one</HintAction>.</>}
                />
                <FormInput<TradeForm>
                  name="occurredAt"
                  label="Occurred at (UTC)"
                  type="datetime-local"
                  hint={<>When the customer paid. <HintAction onClick={() => set('occurredAt', new Date().toISOString().slice(0, 16))}>Use now</HintAction></>}
                />
                <FormSelect<TradeForm> name="currency" label="Currency">
                  {CURRENCIES.map((value) => <option key={value} value={value}>{value}</option>)}
                </FormSelect>
                <FormInput<TradeForm> name="gross" label={`Gross amount (${currency})`} inputMode="decimal" placeholder={isCurrency(currency) ? exampleAmount(currency) : ''} hint="Exact decimals for the currency; no grouping separators." />
              </div>
            </FormSection>
            <FormSection title="Fee profile and region" description="Issued to your integration by the marketplace administrator.">
              <div className="grid gap-4 sm:grid-cols-2">
                <FormInput<TradeForm> name="corporateCode" label="Corporate code" inputClassName="font-mono" placeholder="DEMO-STANDARD" />
                <FormInput<TradeForm> name="regionCode" label="Region code" inputClassName="font-mono" placeholder="DEMO-NONE" hint="DEMO-NONE when no regional deduction applies." />
              </div>
              <FormInput<TradeForm> name="profileId" label="Stable profile ID" inputClassName="font-mono text-mono-md" placeholder="00000000-0000-0000-0000-000000000000" />
            </FormSection>
          </Card>
          <Card className="p-5 sm:p-6">
            <BeneficiaryFields />
          </Card>
          <Banner>Processor fee, commission, regional deductions, escrow and payables are calculated by the backend from the published configuration. Nothing is calculated in the browser.</Banner>
          <InlineError error={submit.error} />
          <div className="flex flex-col-reverse gap-3 sm:flex-row sm:justify-end">
            <Button variant="outline" onClick={() => void navigate('/settlements')}>Cancel</Button>
            <Button type="submit" loading={submit.isPending}>Submit settlement</Button>
          </div>
        </form>
      </FormProvider>
    </Page>
  );
}
