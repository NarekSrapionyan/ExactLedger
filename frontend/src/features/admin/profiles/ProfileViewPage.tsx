import { useNavigate, useParams } from 'react-router';
import { useGetV1FeeProfiles } from '@/api/generated/endpoints/configuration/configuration';
import type { ProfileResponse } from '@/api/generated/model';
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
import { formatMoneyValue } from '@/lib/money';
import { VersionHistory } from '../versions/VersionHistory';

type Example = ProfileResponse['content']['fixtures'][number];

const EXAMPLE_COLUMNS: Column<Example>[] = [
  { key: 'note', header: 'Example', render: (row) => <span className="block min-w-[200px]">{row.note}</span> },
  { key: 'gross', header: 'Gross', align: 'right', render: (row) => <Money value={row.gross} size="body" /> },
  { key: 'commission', header: 'Commission', align: 'right', render: (row) => <Money value={row.expectedCommission} size="body" /> },
  { key: 'processor', header: 'Processor', align: 'right', render: (row) => <Money value={row.expectedProcessor} size="body" /> },
  { key: 'share', header: 'Share', align: 'right', render: (row) => <Money value={row.share} size="body" /> },
  { key: 'escrow', header: 'Escrow', align: 'right', render: (row) => <Money value={row.expectedEscrow} size="body" tone="warning" /> },
  { key: 'payable', header: 'Payable', align: 'right', render: (row) => <Money value={row.expectedPayable} size="body" tone="success" /> },
];

function Terms({ profile }: { profile: ProfileResponse }) {
  const c = profile.content;
  const processor = [`${formatRateUnits(c.processorRateUnits)} + ${formatMoneyValue(c.processorFixed)}`, c.processorFloor ? `min. ${formatMoneyValue(c.processorFloor)}` : null, c.processorCap ? `max. ${formatMoneyValue(c.processorCap)}` : null];
  return (
    <dl className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
      <KeyValue label="Client">{c.clientId}</KeyValue>
      <KeyValue label="Currency">{c.currency}</KeyValue>
      <KeyValue label="Effective (UTC)"><span className="tnum">{formatDate(c.effectiveFrom)} – {formatDate(c.effectiveTo)}</span></KeyValue>
      <KeyValue label="Platform commission">{formatRateUnits(c.commissionRateUnits)} of gross</KeyValue>
      <KeyValue label="Processor fee">{processor.filter(Boolean).join(', ')}</KeyValue>
      <KeyValue label="Rounding">{c.roundingMode}</KeyValue>
      <KeyValue label="Escrow">{Number(c.holdDays) === 0 ? 'None' : `${formatRateUnits(c.escrowRateUnits)} of the share for ${String(c.holdDays)} days`}</KeyValue>
      <KeyValue label="Data">{c.isSynthetic ? 'Synthetic teaching values' : 'Real terms'}</KeyValue>
      <KeyValue label="Stable profile ID"><IdValue value={c.profileId} /></KeyValue>
      <KeyValue label="Commission account"><IdValue value={c.commissionAccountId} short /></KeyValue>
      <KeyValue label="Processor account"><IdValue value={c.processorAccountId} short /></KeyValue>
      <KeyValue label="Source note" className="sm:col-span-2 xl:col-span-3">{c.sourceNote}</KeyValue>
    </dl>
  );
}

/** A fee profile version, read-only (Auditors, and Admins for published versions). */
export function ProfileViewPage() {
  const { id = '' } = useParams();
  const navigate = useNavigate();
  const canManage = usePermission('manageConfiguration');
  const profiles = useGetV1FeeProfiles();
  const profile = profiles.data?.find((item) => item.id === id);
  const title = profile ? `${profile.content.corporateCode} v${String(profile.content.version)}` : 'Fee profile';

  return (
    <Page
      title={title}
      breadcrumbs={[{ label: 'Fee profiles', to: '/admin?section=profiles' }, { label: title, mono: true }]}
      actions={canManage && profile && (profile.publishedAtUtc ? (
        <Button variant="outline" icon="content_copy" onClick={() => void navigate(`/admin/profiles/new?from=${profile.id}`)}>New version</Button>
      ) : (
        <Button icon="edit" onClick={() => void navigate(`/admin/profiles/${profile.id}`)}>Edit draft</Button>
      ))}
    >
      {profiles.isPending ? (
        <KpiSkeleton />
      ) : profiles.isError ? (
        <Card><ErrorState error={profiles.error} onRetry={() => void profiles.refetch()} /></Card>
      ) : !profile ? (
        <Card><EmptyState icon="search_off" title="This fee profile version was not found" /></Card>
      ) : (
        <div className="grid grid-cols-12 gap-5">
          <div className="col-span-12 xl:col-span-8">
            <Card className="p-5 sm:p-6">
              <div className="mb-5 flex flex-wrap items-center gap-2">
                {profile.publishedAtUtc ? <Badge tone="success" icon="verified">Published</Badge> : <Badge tone="warning">Draft</Badge>}
                {profile.publishedAtUtc && <span className="text-body-sm text-on-surface-variant">by <span title={profile.publishedBy ?? undefined}>{profile.publishedBy ? `user ${shortId(profile.publishedBy)}` : 'unknown'}</span> · {formatFullDateTime(profile.publishedAtUtc)}</span>}
              </div>
              <Terms profile={profile} />
            </Card>
          </div>
          <div className="col-span-12 xl:col-span-4">
            <VersionHistory
              basePath="/admin/profiles"
              currentId={profile.id}
              versions={(profiles.data ?? []).filter((item) => item.content.profileId === profile.content.profileId).map((item) => ({ id: item.id, ...item.content, publishedAtUtc: item.publishedAtUtc }))}
            />
          </div>
          <Card className="col-span-12 overflow-hidden">
            <CardHeader title="Worked examples" description="Expected results the backend checks before publishing. They are not calculation inputs." />
            {profile.content.fixtures.length === 0 ? (
              <EmptyState icon="calculate" title="No examples" className="py-8" />
            ) : (
              <DataTable caption="Worked examples" columns={EXAMPLE_COLUMNS} rows={profile.content.fixtures} rowKey={(row) => `${row.note}-${row.gross.amount}`} />
            )}
          </Card>
        </div>
      )}
    </Page>
  );
}
