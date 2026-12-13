import { useNavigate, useParams } from 'react-router';
import { useGetV1DeductionTypes, useGetV1Regions, useGetV1Rules } from '@/api/generated/endpoints/configuration/configuration';
import type { RuleResponse } from '@/api/generated/model';
import { Page } from '@/components/shell/Page';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card, CardHeader } from '@/components/ui/Card';
import { IdValue } from '@/components/ui/CopyButton';
import { DataTable, type Column } from '@/components/ui/DataTable';
import { KeyValue } from '@/components/ui/Layout';
import { Money } from '@/components/ui/Money';
import { KpiSkeleton } from '@/components/ui/Skeleton';
import { EmptyState, ErrorState } from '@/components/ui/States';
import { usePermission } from '@/features/auth/authContext';
import { formatDate, formatFullDateTime, formatRateUnits, shortId } from '@/lib/format';
import { VersionHistory } from '../versions/VersionHistory';

type Example = RuleResponse['content']['fixtures'][number];

const EXAMPLE_COLUMNS: Column<Example>[] = [
  { key: 'note', header: 'Example', render: (row) => <span className="block min-w-[200px]">{row.note}</span> },
  { key: 'gross', header: 'Gross', align: 'right', render: (row) => <Money value={row.gross} size="body" /> },
  { key: 'deduction', header: 'Expected deduction', align: 'right', render: (row) => <Money value={row.expectedDeduction} size="body" /> },
];

/** A regional rule version, read-only (Auditors, and Admins for published versions). */
export function RuleViewPage() {
  const { id = '' } = useParams();
  const navigate = useNavigate();
  const canManage = usePermission('manageConfiguration');
  const rules = useGetV1Rules();
  const regions = useGetV1Regions();
  const types = useGetV1DeductionTypes();
  const rule = rules.data?.find((item) => item.id === id);
  const c = rule?.content;
  const title = c ? `${c.regionCode}-${c.deductionTypeCode} v${String(c.version)}` : 'Regional rule';
  const regionName = regions.data?.find((region) => region.code === c?.regionCode)?.name;
  const typeName = types.data?.find((type) => type.code === c?.deductionTypeCode)?.name;

  return (
    <Page
      title={title}
      breadcrumbs={[{ label: 'Regional rules', to: '/admin?section=rules' }, { label: title, mono: true }]}
      actions={canManage && rule && (rule.publishedAtUtc ? (
        <Button variant="outline" icon="content_copy" onClick={() => void navigate(`/admin/rules/new?from=${rule.id}`)}>New version</Button>
      ) : (
        <Button icon="edit" onClick={() => void navigate(`/admin/rules/${rule.id}`)}>Edit draft</Button>
      ))}
    >
      {rules.isPending ? (
        <KpiSkeleton />
      ) : rules.isError ? (
        <Card><ErrorState error={rules.error} onRetry={() => void rules.refetch()} /></Card>
      ) : !rule || !c ? (
        <Card><EmptyState icon="search_off" title="This rule version was not found" /></Card>
      ) : (
        <div className="grid grid-cols-12 gap-5">
          <div className="col-span-12 flex flex-col gap-5 xl:col-span-8">
            <Card className="p-5 sm:p-6">
              <div className="mb-5 flex flex-wrap items-center gap-2">
                {rule.publishedAtUtc ? <Badge tone="success" icon="verified">Published</Badge> : <Badge tone="warning">Draft</Badge>}
                {c.isSynthetic && <Badge>Synthetic rate</Badge>}
                {rule.publishedAtUtc && <span className="text-body-sm text-on-surface-variant">by <span title={rule.publishedBy ?? undefined}>{rule.publishedBy ? `user ${shortId(rule.publishedBy)}` : 'unknown'}</span> · {formatFullDateTime(rule.publishedAtUtc)}</span>}
              </div>
              <dl className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
                <KeyValue label="Region">{c.regionCode}{regionName ? ` · ${regionName}` : ''}</KeyValue>
                <KeyValue label="Deduction type">{c.deductionTypeCode}{typeName ? ` · ${typeName}` : ''}</KeyValue>
                <KeyValue label="Currency">{c.currency}</KeyValue>
                <KeyValue label="Rate">{formatRateUnits(c.rateUnits)} of {c.calculationBase.toLowerCase()}</KeyValue>
                <KeyValue label="Sequence">{String(c.sequence)} (rules of a region apply in this order)</KeyValue>
                <KeyValue label="Rounding">{c.roundingMode}</KeyValue>
                <KeyValue label="Effective (UTC)"><span className="tnum">{formatDate(c.effectiveFrom)} – {formatDate(c.effectiveTo)}</span></KeyValue>
                <KeyValue label="Beneficiary account"><IdValue value={c.beneficiaryAccountId} short /></KeyValue>
                <KeyValue label="Stable rule ID"><IdValue value={c.ruleId} short /></KeyValue>
                <KeyValue label="Source note" className="sm:col-span-2 xl:col-span-3">{c.sourceNote}</KeyValue>
              </dl>
            </Card>
            <Card className="overflow-hidden">
              <CardHeader title="Worked examples" description="Expected deductions the backend checks before publishing." />
              {c.fixtures.length === 0 ? (
                <EmptyState icon="calculate" title="No examples" className="py-8" />
              ) : (
                <DataTable caption="Worked examples" columns={EXAMPLE_COLUMNS} rows={c.fixtures} rowKey={(row) => `${row.note}-${row.gross.amount}`} />
              )}
            </Card>
          </div>
          <div className="col-span-12 xl:col-span-4">
            <VersionHistory
              basePath="/admin/rules"
              currentId={rule.id}
              versions={(rules.data ?? []).filter((item) => item.content.ruleId === c.ruleId).map((item) => ({ id: item.id, ...item.content, publishedAtUtc: item.publishedAtUtc }))}
            />
          </div>
        </div>
      )}
    </Page>
  );
}
