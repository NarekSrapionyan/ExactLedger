import { useState } from 'react';
import { useNavigate } from 'react-router';
import { useGetV1FeeProfiles } from '@/api/generated/endpoints/configuration/configuration';
import type { ProfileResponse } from '@/api/generated/model';
import { QueryView } from '@/components/QueryView';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input } from '@/components/ui/Field';
import { Pagination } from '@/components/ui/Pagination';
import { EmptyState } from '@/components/ui/States';
import { formatDate, formatRateUnits } from '@/lib/format';
import { formatMoneyValue } from '@/lib/money';
import { PublishDialog } from '../versions/PublishDialog';
import { useVersionActions } from '../versions/useVersionActions';
import { VersionCard } from '../versions/VersionCard';

const PAGE_SIZE = 10;

function sortVersions(list: readonly ProfileResponse[]): ProfileResponse[] {
  return [...list].sort((a, b) =>
    Number(Boolean(a.publishedAtUtc)) - Number(Boolean(b.publishedAtUtc)) ||
    a.content.corporateCode.localeCompare(b.content.corporateCode) ||
    Number(b.content.version) - Number(a.content.version));
}

/** Corporate fee profiles: drafts first, then published versions, searchable by corporate code. */
export function ProfilesSection({ canManage }: { canManage: boolean }) {
  const navigate = useNavigate();
  const profiles = useGetV1FeeProfiles();
  const { validate, publish, results } = useVersionActions('profile');
  const [search, setSearch] = useState('');
  const [page, setPage] = useState(0);
  const [publishing, setPublishing] = useState<ProfileResponse | null>(null);
  const title = (profile: ProfileResponse) => `${profile.content.corporateCode} v${String(profile.content.version)}`;

  return (
    <Card className="p-5 sm:p-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h2 className="font-title text-title-lg text-on-surface">Fee profiles</h2>
          <p className="mt-1 max-w-2xl text-body-md text-on-surface-variant">Draft a version, validate it against its worked examples, then publish. Commission, processor fee, rounding and escrow per client, corporate code and currency.</p>
        </div>
        {canManage && <Button icon="add" onClick={() => void navigate('/admin/profiles/new')}>New fee profile</Button>}
      </div>
      <Input className="mt-5" placeholder="Filter by corporate code" aria-label="Filter by corporate code" value={search} onChange={(event) => { setSearch(event.target.value); setPage(0); }} />
      <div className="mt-4">
        <QueryView query={profiles}>
          {(data) => {
            const filtered = sortVersions(data).filter((profile) => profile.content.corporateCode.toLowerCase().includes(search.trim().toLowerCase()));
            if (filtered.length === 0) return <EmptyState icon="tune" title="No fee profiles match" />;
            const visible = filtered.slice(page * PAGE_SIZE, (page + 1) * PAGE_SIZE);
            return (
              <>
                <div className="flex flex-col gap-3">
                  {visible.map((profile) => (
                    <VersionCard
                      key={profile.id}
                      title={title(profile)}
                      subtitle={`${profile.content.currency} · ${profile.content.clientId} · effective ${formatDate(profile.content.effectiveFrom)} – ${formatDate(profile.content.effectiveTo)}`}
                      published={Boolean(profile.publishedAtUtc)}
                      viewTo={`/admin/profiles/${profile.id}/view`}
                      details={
                        <>
                          <p className="font-mono text-mono-md text-on-surface tnum">
                            Commission {formatRateUnits(profile.content.commissionRateUnits)} · Processor {formatRateUnits(profile.content.processorRateUnits)} + {formatMoneyValue(profile.content.processorFixed)} · Escrow {formatRateUnits(profile.content.escrowRateUnits)} for {String(profile.content.holdDays)} days · {profile.content.fixtures.length} examples
                          </p>
                          <p className="mt-1 break-all text-body-sm text-on-surface-variant">
                            Stable profile ID for integrators: <span className="font-mono text-mono-sm text-on-surface">{profile.content.profileId}</span>
                          </p>
                        </>
                      }
                      validation={results[profile.id]}
                      canManage={canManage}
                      validating={validate.isPending && validate.variables === profile.id}
                      onEdit={() => void navigate(`/admin/profiles/${profile.id}`)}
                      onValidate={() => validate.mutate(profile.id)}
                      onPublish={() => { publish.reset(); setPublishing(profile); }}
                      onNewVersion={() => void navigate(`/admin/profiles/new?from=${profile.id}`)}
                    />
                  ))}
                </div>
                <div className="-mx-5 mt-4 sm:-mx-6">
                  <Pagination
                    summary={`Showing ${page * PAGE_SIZE + 1}–${page * PAGE_SIZE + visible.length} of ${filtered.length} versions`}
                    hasPrevious={page > 0}
                    hasNext={(page + 1) * PAGE_SIZE < filtered.length}
                    onPrevious={() => setPage(page - 1)}
                    onNext={() => setPage(page + 1)}
                  />
                </div>
              </>
            );
          }}
        </QueryView>
      </div>
      <PublishDialog
        title={publishing ? title(publishing) : null}
        pending={publish.isPending}
        error={publish.error}
        onClose={() => setPublishing(null)}
        onConfirm={() => publishing && publish.mutate(publishing.id, { onSuccess: () => setPublishing(null) })}
      />
    </Card>
  );
}
