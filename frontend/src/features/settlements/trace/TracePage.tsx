import { useParams } from 'react-router';
import { useReadSettlementTrace } from '@/api/generated/endpoints/settlements/settlements';
import type { OwnTraceResponse, SettlementTraceResponse } from '@/api/generated/model';
import { isFullSettlement } from '@/api/settlement';
import { Page } from '@/components/shell/Page';
import { Card, CardHeader } from '@/components/ui/Card';
import { IdValue } from '@/components/ui/CopyButton';
import { DataTable, type Column } from '@/components/ui/DataTable';
import { Banner, KeyValue, Mono } from '@/components/ui/Layout';
import { Money } from '@/components/ui/Money';
import { TableSkeleton } from '@/components/ui/Skeleton';
import { ErrorState } from '@/components/ui/States';
import { formatFullDateTime, shortId } from '@/lib/format';
import { formatMoneyValue } from '@/lib/money';
import { PartyName } from '../detail/PartyName';
import { settlementReference } from '../reference';
import { roundingLabel, stepExplanation, stepInputs, stepLabel } from './traceSteps';

type Row = SettlementTraceResponse & { index: number };

const COLUMNS: Column<Row>[] = [
  { key: 'index', header: '#', render: (row) => <span className="tnum text-on-surface-variant">{row.index}</span> },
  {
    key: 'step',
    header: 'Step',
    render: (row) => (
      <div className="min-w-[220px]">
        <p className="font-label text-label-lg">{stepLabel(row.step)}</p>
        <p className="text-body-sm text-on-surface-variant">{stepExplanation(row.step)}</p>
      </div>
    ),
  },
  {
    key: 'line',
    header: 'Beneficiary',
    render: (row) => (row.lineId ? <div className="min-w-[120px]"><Mono>{row.lineId}</Mono><p className="whitespace-nowrap text-body-sm text-on-surface-variant"><PartyName partyId={row.partyId} /></p></div> : <span className="text-on-surface-variant">Platform</span>),
  },
  { key: 'base', header: 'Base', align: 'right', render: (row) => <Money value={row.base} size="body" tone="muted" /> },
  {
    key: 'inputs',
    header: 'Inputs and rounding',
    render: (row) => (
      <ul className="min-w-[180px] text-body-sm text-on-surface-variant tnum">
        {[...stepInputs(row), roundingLabel(row.roundingMode)].filter(Boolean).map((part) => <li key={part}>{part}</li>)}
      </ul>
    ),
  },
  { key: 'result', header: 'Result', align: 'right', render: (row) => <Money value={row.result} size="title-md" /> },
];

function FullTrace({ trace }: { trace: readonly SettlementTraceResponse[] }) {
  return (
    <DataTable
      caption="Calculation trace"
      columns={COLUMNS}
      rows={trace.map((step, index) => ({ ...step, index: index + 1 }))}
      rowKey={(row) => String(row.index)}
      renderMobile={(row) => (
        <div>
          <div className="flex items-start justify-between gap-3">
            <p className="font-label text-label-lg">{row.index}. {stepLabel(row.step)}</p>
            <Money value={row.result} size="title-md" />
          </div>
          {row.lineId && <p className="mt-0.5 text-body-sm text-on-surface-variant"><Mono>{row.lineId}</Mono> · <PartyName partyId={row.partyId} /></p>}
          <p className="mt-1 text-body-sm text-on-surface-variant tnum">
            {[`Base ${formatMoneyValue(row.base)}`, ...stepInputs(row), roundingLabel(row.roundingMode)].filter(Boolean).join(' · ')}
          </p>
        </div>
      )}
    />
  );
}

function OwnTrace({ trace }: { trace: readonly OwnTraceResponse[] }) {
  return (
    <ul className="divide-y divide-outline-variant border-t border-outline-variant">
      {trace.map((step, index) => (
        <li key={`${step.step}-${index}`} className="flex items-start justify-between gap-4 px-5 py-3.5">
          <div className="min-w-0">
            <p className="font-label text-label-lg text-on-surface">{stepLabel(step.step)}</p>
            <p className="text-body-sm text-on-surface-variant">{stepExplanation(step.step)}</p>
          </div>
          <Money value={step.result} size="title-md" />
        </li>
      ))}
    </ul>
  );
}

/**
 * The complete calculation trace of a settlement (GET /v1/settlements/{id}/trace, FR-SPL-06):
 * every step the backend took, in order, with its base, rate, fraction, rounding and exact result.
 * Payees receive only the results of their own lines.
 */
export function TracePage() {
  const { id = '' } = useParams();
  const trace = useReadSettlementTrace(id);
  const data = trace.data;
  const reference = data && isFullSettlement(data) ? settlementReference({ id: data.id, tradeId: data.input.tradeId }) : `STL-${shortId(id).toUpperCase()}`;

  return (
    <Page title="Calculation trace" breadcrumbs={[{ label: 'Settlements', to: '/settlements' }, { label: reference, to: `/settlements/${id}`, mono: true }, { label: 'Calculation trace' }]}>
      {trace.isPending ? (
        <Card><TableSkeleton rows={8} columns={5} /></Card>
      ) : trace.isError || !data ? (
        <Card><ErrorState error={trace.error} onRetry={() => void trace.refetch()} /></Card>
      ) : isFullSettlement(data) ? (
        <div className="flex flex-col gap-5">
          <Card className="p-5 sm:p-6">
            <dl className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
              <KeyValue label="Gross"><Money value={data.input.gross} size="title-lg" /></KeyValue>
              <KeyValue label="Fee profile"><Mono>{data.snapshot.profile.content.corporateCode} v{String(data.snapshot.profile.content.version)}</Mono></KeyValue>
              <KeyValue label="Posted (UTC)"><span className="tnum">{formatFullDateTime(data.postedAtUtc)}</span></KeyValue>
              <KeyValue label="Result hash"><IdValue value={data.resultHash} short /></KeyValue>
            </dl>
          </Card>
          <Card className="overflow-hidden">
            <CardHeader title={`${data.trace.length} calculation steps`} description="Exactly as stored with the settlement. Each step works in exact minor units (cents, yen, fils) and rounds at most once." />
            <FullTrace trace={data.trace} />
          </Card>
          <Banner>Replaying the settlement re-runs these steps from the stored input and configuration snapshot and must reproduce the same result hash. See “Journal reference &amp; verification” on the settlement.</Banner>
        </div>
      ) : (
        <Card className="overflow-hidden">
          <CardHeader title="Your lines of this settlement" description="Payees see the results of their own allocation steps only." />
          <OwnTrace trace={data.trace} />
        </Card>
      )}
    </Page>
  );
}
