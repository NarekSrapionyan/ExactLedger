import { useSearchParams } from 'react-router';
import { Page } from '@/components/shell/Page';
import { Tabs } from '@/components/ui/Tabs';
import { Banner } from '@/components/ui/Layout';
import { usePermission } from '@/features/auth/authContext';
import { ParticipantsSection } from './participants/ParticipantsSection';
import { ProfilesSection } from './profiles/ProfilesSection';
import { RulesSection } from './rules/RulesSection';
import { TaxonomySection } from './taxonomy/TaxonomySection';

type Section = 'participants' | 'profiles' | 'rules' | 'taxonomy';
const SECTIONS: Array<{ value: Section; label: string }> = [
  { value: 'participants', label: 'Participants' },
  { value: 'profiles', label: 'Fee profiles' },
  { value: 'rules', label: 'Regional rules' },
  { value: 'taxonomy', label: 'Regions & deduction types' },
];

/**
 * Administration (design 08): participant registration and the versioned configuration the
 * calculation uses. Configuration administrators edit drafts, validate them against their worked
 * examples and publish; Auditors see the same pages read-only.
 */
export function AdministrationPage() {
  const canManage = usePermission('manageConfiguration');
  const [params, setParams] = useSearchParams();
  const requested = params.get('section') as Section | null;
  const section: Section = requested && SECTIONS.some((item) => item.value === requested) ? requested : 'participants';

  return (
    <Page title="Administration">
      {!canManage && <Banner className="mb-5">You have read-only access to configuration. Changes are made by a configuration administrator.</Banner>}
      <Tabs label="Administration section" items={SECTIONS} value={section} onChange={(value) => setParams({ section: value })} className="mb-5" />
      {section === 'participants' && <ParticipantsSection canManage={canManage} />}
      {section === 'profiles' && <ProfilesSection canManage={canManage} />}
      {section === 'rules' && <RulesSection canManage={canManage} />}
      {section === 'taxonomy' && <TaxonomySection canManage={canManage} />}
    </Page>
  );
}
