import { zodResolver } from '@hookform/resolvers/zod';
import { useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { FormProvider, useForm } from 'react-hook-form';
import { Navigate, useNavigate, useParams, useSearchParams } from 'react-router';
import { createProfileDraft, updateProfileDraft } from '@/api/configuration';
import { useGetV1FeeProfiles } from '@/api/generated/endpoints/configuration/configuration';
import type { ProfileResponse } from '@/api/generated/model';
import { Page } from '@/components/shell/Page';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { KpiSkeleton } from '@/components/ui/Skeleton';
import { ErrorState, InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { newProfileForm, profileFormFrom, profileSchema, toProfileRequest, type ProfileForm } from './profileForm';
import { ProfileFields } from './ProfileFields';
import { ProfileFixtures } from './ProfileFixtures';

/** Create a fee profile draft, a new version of a published profile, or edit an existing draft. */
export function ProfileEditorPage() {
  const { id } = useParams();
  const [params] = useSearchParams();
  const fromId = params.get('from');
  const profiles = useGetV1FeeProfiles();
  const editing = id ? profiles.data?.find((profile) => profile.id === id) : undefined;
  const source = fromId ? profiles.data?.find((profile) => profile.id === fromId) : undefined;
  const title = id ? 'Edit fee profile draft' : source ? 'New fee profile version' : 'New fee profile';

  return (
    <Page title={title} breadcrumbs={[{ label: 'Fee profiles', to: '/admin?section=profiles' }, { label: title }]} narrow>
      {(id || fromId) && profiles.isPending ? (
        <KpiSkeleton />
      ) : profiles.isError ? (
        <Card><ErrorState error={profiles.error} onRetry={() => void profiles.refetch()} /></Card>
      ) : id && !editing ? (
        <Card><ErrorState error={new Error('This draft was not found.')} /></Card>
      ) : editing?.publishedAtUtc ? (
        <Navigate to={`/admin/profiles/${id ?? ''}/view`} replace />
      ) : (
        <ProfileEditor key={id ?? fromId ?? 'new'} existing={editing} initial={editing ? profileFormFrom(editing.content, false) : source ? profileFormFrom(source.content, true) : newProfileForm()} />
      )}
    </Page>
  );
}

function ProfileEditor({ existing, initial }: { existing: ProfileResponse | undefined; initial: ProfileForm }) {
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const [error, setError] = useState<unknown>(null);
  const form = useForm<ProfileForm>({ resolver: zodResolver(profileSchema), defaultValues: initial, mode: 'onTouched' });

  const save = form.handleSubmit(async (values) => {
    setError(null);
    try {
      const request = toProfileRequest(values);
      const saved = existing ? await updateProfileDraft(existing.id, request) : await createProfileDraft(request);
      await queryClient.invalidateQueries();
      notify('success', 'Draft saved', `${saved.content.corporateCode} v${String(saved.content.version)}. Validate it, then publish.`);
      void navigate('/admin?section=profiles');
    } catch (failure) {
      setError(failure);
    }
  });

  return (
    <FormProvider {...form}>
      <form onSubmit={(event) => void save(event)} noValidate className="flex flex-col gap-5">
        <Card className="flex flex-col gap-6 p-5 sm:p-6">
          <ProfileFields locked={Boolean(existing) || initial.version !== '1'} />
        </Card>
        <Card className="p-5 sm:p-6">
          <ProfileFixtures />
        </Card>
        <InlineError error={error} />
        <div className="flex flex-col-reverse gap-3 sm:flex-row sm:justify-end">
          <Button variant="outline" onClick={() => void navigate('/admin?section=profiles')}>Cancel</Button>
          <Button type="submit" loading={form.formState.isSubmitting}>Save draft</Button>
        </div>
      </form>
    </FormProvider>
  );
}
