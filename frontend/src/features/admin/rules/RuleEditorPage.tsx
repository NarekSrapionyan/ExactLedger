import { zodResolver } from '@hookform/resolvers/zod';
import { useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { FormProvider, useForm } from 'react-hook-form';
import { Navigate, useNavigate, useParams, useSearchParams } from 'react-router';
import { createRuleDraft, updateRuleDraft } from '@/api/configuration';
import { useGetV1Rules } from '@/api/generated/endpoints/configuration/configuration';
import type { RuleResponse } from '@/api/generated/model';
import { Page } from '@/components/shell/Page';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { KpiSkeleton } from '@/components/ui/Skeleton';
import { ErrorState, InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { newRuleForm, ruleFormFrom, ruleSchema, toRuleRequest, type RuleForm } from './ruleForm';
import { RuleFields } from './RuleFields';

/** Create a regional rule draft, a new version of a published rule, or edit an existing draft. */
export function RuleEditorPage() {
  const { id } = useParams();
  const [params] = useSearchParams();
  const fromId = params.get('from');
  const rules = useGetV1Rules();
  const editing = id ? rules.data?.find((rule) => rule.id === id) : undefined;
  const source = fromId ? rules.data?.find((rule) => rule.id === fromId) : undefined;
  const title = id ? 'Edit regional rule draft' : source ? 'New regional rule version' : 'New regional rule';

  return (
    <Page title={title} breadcrumbs={[{ label: 'Regional rules', to: '/admin?section=rules' }, { label: title }]} narrow>
      {(id || fromId) && rules.isPending ? (
        <KpiSkeleton />
      ) : rules.isError ? (
        <Card><ErrorState error={rules.error} onRetry={() => void rules.refetch()} /></Card>
      ) : id && !editing ? (
        <Card><ErrorState error={new Error('This draft was not found.')} /></Card>
      ) : editing?.publishedAtUtc ? (
        <Navigate to={`/admin/rules/${id ?? ''}/view`} replace />
      ) : (
        <RuleEditor key={id ?? fromId ?? 'new'} existing={editing} initial={editing ? ruleFormFrom(editing.content, false) : source ? ruleFormFrom(source.content, true) : newRuleForm()} />
      )}
    </Page>
  );
}

function RuleEditor({ existing, initial }: { existing: RuleResponse | undefined; initial: RuleForm }) {
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const [error, setError] = useState<unknown>(null);
  const form = useForm<RuleForm>({ resolver: zodResolver(ruleSchema), defaultValues: initial, mode: 'onTouched' });

  const save = form.handleSubmit(async (values) => {
    setError(null);
    try {
      const request = toRuleRequest(values);
      const saved = existing ? await updateRuleDraft(existing.id, request) : await createRuleDraft(request);
      await queryClient.invalidateQueries();
      notify('success', 'Draft saved', `${saved.content.regionCode}-${saved.content.deductionTypeCode} v${String(saved.content.version)}. Validate it, then publish.`);
      void navigate('/admin?section=rules');
    } catch (failure) {
      setError(failure);
    }
  });

  return (
    <FormProvider {...form}>
      <form onSubmit={(event) => void save(event)} noValidate className="flex flex-col gap-5">
        <RuleFields locked={Boolean(existing) || initial.version !== '1'} />
        <InlineError error={error} />
        <div className="flex flex-col-reverse gap-3 sm:flex-row sm:justify-end">
          <Button variant="outline" onClick={() => void navigate('/admin?section=rules')}>Cancel</Button>
          <Button type="submit" loading={form.formState.isSubmitting}>Save draft</Button>
        </div>
      </form>
    </FormProvider>
  );
}
