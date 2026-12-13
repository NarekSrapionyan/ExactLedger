import { useState } from 'react';
import { useNavigate } from 'react-router';
import { useGetV1Rules } from '@/api/generated/endpoints/configuration/configuration';
import type { RuleResponse } from '@/api/generated/model';
import { QueryView } from '@/components/QueryView';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input } from '@/components/ui/Field';
import { Pagination } from '@/components/ui/Pagination';
import { EmptyState } from '@/components/ui/States';
import { formatDate, formatRateUnits } from '@/lib/format';
import { PublishDialog } from '../versions/PublishDialog';
import { useVersionActions } from '../versions/useVersionActions';
import { VersionCard } from '../versions/VersionCard';

const PAGE_SIZE = 10;

function ruleTitle(rule: RuleResponse): string {
  return `${rule.content.regionCode}-${rule.content.deductionTypeCode} v${String(rule.content.version)}`;
}

/** Regional deduction rules: gross-based levies per region, deduction type and currency. */
export function RulesSection({ canManage }: { canManage: boolean }) {
  const navigate = useNavigate();
  const rules = useGetV1Rules();
  const { validate, publish, results } = useVersionActions('rule');
  const [search, setSearch] = useState('');
  const [page, setPage] = useState(0);
  const [publishing, setPublishing] = useState<RuleResponse | null>(null);

  return (
    <Card className="p-5 sm:p-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h2 className="font-title text-title-lg text-on-surface">Regional rules</h2>
          <p className="mt-1 max-w-2xl text-body-md text-on-surface-variant">Gross-based deductions applied to trades in a region, in sequence order. Values here are synthetic teaching examples, not legal rates.</p>
        </div>
        {canManage && <Button icon="add" onClick={() => void navigate('/admin/rules/new')}>New regional rule</Button>}
      </div>
      <Input className="mt-5" placeholder="Filter by region or deduction type" aria-label="Filter by region or deduction type" value={search} onChange={(event) => { setSearch(event.target.value); setPage(0); }} />
      <div className="mt-4">
        <QueryView query={rules}>
          {(data) => {
            const needle = search.trim().toLowerCase();
            const filtered = [...data]
              .sort((a, b) => Number(Boolean(a.publishedAtUtc)) - Number(Boolean(b.publishedAtUtc)) || ruleTitle(a).localeCompare(ruleTitle(b)))
              .filter((rule) => ruleTitle(rule).toLowerCase().includes(needle));
            if (filtered.length === 0) return <EmptyState icon="gavel" title="No regional rules match" description="Regions without rules settle with an explicit “no deduction” result." />;
            const visible = filtered.slice(page * PAGE_SIZE, (page + 1) * PAGE_SIZE);
            return (
              <>
                <div className="flex flex-col gap-3">
                  {visible.map((rule) => (
                    <VersionCard
                      key={rule.id}
                      title={ruleTitle(rule)}
                      subtitle={`${rule.content.currency} · sequence ${String(rule.content.sequence)} · effective ${formatDate(rule.content.effectiveFrom)} – ${formatDate(rule.content.effectiveTo)}`}
                      published={Boolean(rule.publishedAtUtc)}
                      viewTo={`/admin/rules/${rule.id}/view`}
                      details={
                        <p className="font-mono text-mono-md text-on-surface tnum">
                          {formatRateUnits(rule.content.rateUnits)} of gross · {rule.content.roundingMode} · {rule.content.fixtures.length} examples{rule.content.isSynthetic ? ' · synthetic' : ''}
                        </p>
                      }
                      validation={results[rule.id]}
                      canManage={canManage}
                      validating={validate.isPending && validate.variables === rule.id}
                      onEdit={() => void navigate(`/admin/rules/${rule.id}`)}
                      onValidate={() => validate.mutate(rule.id)}
                      onPublish={() => { publish.reset(); setPublishing(rule); }}
                      onNewVersion={() => void navigate(`/admin/rules/new?from=${rule.id}`)}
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
        title={publishing ? ruleTitle(publishing) : null}
        pending={publish.isPending}
        error={publish.error}
        onClose={() => setPublishing(null)}
        onConfirm={() => publishing && publish.mutate(publishing.id, { onSuccess: () => setPublishing(null) })}
      />
    </Card>
  );
}
