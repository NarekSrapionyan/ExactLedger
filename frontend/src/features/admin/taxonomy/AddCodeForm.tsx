import { zodResolver } from '@hookform/resolvers/zod';
import { useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { z } from 'zod';
import { usePostV1DeductionTypes, usePostV1Regions } from '@/api/generated/endpoints/configuration/configuration';
import { Button } from '@/components/ui/Button';
import { Field, Input } from '@/components/ui/Field';
import { InlineError } from '@/components/ui/States';
import { useToast } from '@/components/ui/toastContext';
import { codeSchema } from '../validation';

// KnowledgeService: names ≤ 200, descriptions ≤ 2000 characters, both non-empty.
const schema = z.object({
  code: codeSchema,
  name: z.string().trim().min(1, 'Enter a name.').max(200, 'Names are at most 200 characters.'),
  description: z.string().trim().max(2000, 'Descriptions are at most 2000 characters.'),
});
type AddForm = z.infer<typeof schema>;

/** Adds a region or a deduction type. */
export function AddCodeForm({ kind }: { kind: 'region' | 'deduction-type' }) {
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const addRegion = usePostV1Regions();
  const addType = usePostV1DeductionTypes();
  const mutation = kind === 'region' ? addRegion : addType;
  const form = useForm<AddForm>({ resolver: zodResolver(schema), defaultValues: { code: '', name: '', description: '' } });

  const submit = form.handleSubmit(async ({ code, name, description }) => {
    if (kind === 'deduction-type' && description === '') {
      form.setError('description', { message: 'Describe the deduction type.' });
      return;
    }
    try {
      if (kind === 'region') await addRegion.mutateAsync({ data: { code, name } });
      else await addType.mutateAsync({ data: { code, name, description } });
      await queryClient.invalidateQueries();
      notify('success', kind === 'region' ? 'Region added' : 'Deduction type added', code);
      form.reset();
    } catch {
      // Shown inline below.
    }
  });

  return (
    <form className="flex flex-col gap-3" onSubmit={(event) => void submit(event)} noValidate>
      <div className="grid gap-3 sm:grid-cols-[minmax(0,180px)_1fr]">
        <Field label="Code" error={form.formState.errors.code?.message}>
          {({ id, describedBy, invalid }) => <Input id={id} aria-describedby={describedBy} invalid={invalid} placeholder={kind === 'region' ? 'DEMO-C' : 'DEMO-LEVY'} className="font-mono" {...form.register('code')} />}
        </Field>
        <Field label="Name" error={form.formState.errors.name?.message}>
          {({ id, describedBy, invalid }) => <Input id={id} aria-describedby={describedBy} invalid={invalid} {...form.register('name')} />}
        </Field>
      </div>
      {kind === 'deduction-type' && (
        <Field label="Description" error={form.formState.errors.description?.message}>
          {({ id, describedBy, invalid }) => <Input id={id} aria-describedby={describedBy} invalid={invalid} {...form.register('description')} />}
        </Field>
      )}
      <InlineError error={mutation.error} />
      <div className="flex justify-end">
        <Button type="submit" size="sm" icon="add" loading={mutation.isPending}>{kind === 'region' ? 'Add region' : 'Add deduction type'}</Button>
      </div>
    </form>
  );
}
