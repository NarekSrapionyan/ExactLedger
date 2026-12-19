import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import {
  postV1FeeProfilesIdPublish,
  postV1FeeProfilesIdValidate,
  postV1RulesIdPublish,
  postV1RulesIdValidate,
} from '@/api/generated/endpoints/configuration/configuration';
import { errorMessage } from '@/api/errors';
import { useToast } from '@/components/ui/toastContext';

export type VersionKind = 'profile' | 'rule';

/**
 * Validate (run the attached worked examples, no side effects) and publish (validate again and
 * publish atomically; the version becomes immutable) for fee profiles and regional rules.
 */
export function useVersionActions(kind: VersionKind) {
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const [results, setResults] = useState<Record<string, boolean>>({});

  const validate = useMutation({
    mutationFn: (id: string) => (kind === 'profile' ? postV1FeeProfilesIdValidate(id) : postV1RulesIdValidate(id)),
    onSuccess: (result, id) => {
      setResults((current) => ({ ...current, [id]: result.passed }));
      notify(result.passed ? 'success' : 'error', result.passed ? 'All examples pass' : 'An example failed', result.passed ? 'This draft can be published.' : 'Correct the draft or its expected results.');
    },
    onError: (error, id) => {
      setResults((current) => ({ ...current, [id]: false }));
      notify('error', 'Validation failed', errorMessage(error));
    },
  });

  const publish = useMutation({
    mutationFn: (id: string) => (kind === 'profile' ? postV1FeeProfilesIdPublish(id) : postV1RulesIdPublish(id)),
    onSuccess: async () => {
      await queryClient.invalidateQueries();
      notify('success', 'Version published', 'It is now immutable and applies to trades in its effective period.');
    },
  });

  return { validate, publish, results };
}
