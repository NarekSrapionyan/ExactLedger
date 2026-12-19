import { useState } from 'react';
import { Link } from 'react-router';
import { useGetV1AuditEvents } from '@/api/generated/endpoints/audit/audit';
import type { AuditEventResponse } from '@/api/generated/model';
import { QueryView } from '@/components/QueryView';
import { Page } from '@/components/shell/Page';
import { UserName } from '@/components/UserName';
import { Card } from '@/components/ui/Card';
import { CopyButton } from '@/components/ui/CopyButton';
import { DataTable, type Column } from '@/components/ui/DataTable';
import { Mono } from '@/components/ui/Layout';
import { Pagination } from '@/components/ui/Pagination';
import { EmptyState } from '@/components/ui/States';
import { useIdentity } from '@/features/auth/authContext';
import { formatFullDateTime, shortId } from '@/lib/format';
import { operationLabel, targetPath } from './auditOperations';

const PAGE_SIZE = 50;

function display(value: string): string {
  return /^[0-9a-f-]{36}$/i.test(value) ? shortId(value) : value;
}

function Target({ event, roles }: { event: AuditEventResponse; roles: readonly string[] }) {
  const to = targetPath(event.operation, event.targetId, roles);
  return to ? (
    <Link to={to} title={event.targetId} className="font-mono text-mono-md text-primary hover:underline">{display(event.targetId)}</Link>
  ) : (
    <Mono title={event.targetId}>{display(event.targetId)}</Mono>
  );
}

/**
 * Audit history (not designed; built from the table pattern). Immutable actor / operation /
 * target / UTC time / correlation records, newest first. Targets link to the audited record.
 */
export function AuditPage() {
  const identity = useIdentity();
  const [offset, setOffset] = useState(0);
  const events = useGetV1AuditEvents({ offset, limit: PAGE_SIZE });

  const columns: Column<AuditEventResponse>[] = [
    { key: 'time', header: 'Occurred (UTC)', render: (event) => <span className="tnum whitespace-nowrap">{formatFullDateTime(event.occurredAtUtc)}</span> },
    {
      key: 'operation',
      header: 'Event',
      render: (event) => (
        <div>
          <p className="font-label text-label-lg text-on-surface">{operationLabel(event.operation)}</p>
          <Mono className="text-mono-sm text-on-surface-variant">{event.operation}</Mono>
        </div>
      ),
    },
    { key: 'actor', header: 'Actor', render: (event) => <UserName userId={event.actorId} fallback="" /> },
    { key: 'target', header: 'Target', render: (event) => <Target event={event} roles={identity.roles} /> },
    {
      key: 'correlation',
      header: 'Correlation',
      render: (event) => (
        <span className="inline-flex items-center gap-1">
          <Mono title={event.correlationId} className="text-on-surface-variant">{event.correlationId.slice(0, 12)}…</Mono>
          <CopyButton value={event.correlationId} label="Copy correlation ID" />
        </span>
      ),
    },
  ];

  return (
    <Page title="Audit history" refreshable>
      <p className="mb-4 text-body-md text-on-surface-variant">Every state change is recorded once and never edited. Share a correlation ID with support to trace one request.</p>
      <Card className="overflow-hidden">
        <QueryView
          query={events}
          isEmpty={(data) => data.length === 0 && offset === 0}
          empty={<EmptyState icon="history" title="No audit events yet" description="Every state change, from settlements to configuration, is recorded here." />}
        >
          {(data) => (
            <>
              <DataTable
                caption="Audit events"
                columns={columns}
                rows={data}
                rowKey={(event) => event.id}
                renderMobile={(event) => (
                  <div>
                    <p className="font-label text-label-lg text-on-surface">{operationLabel(event.operation)}</p>
                    <p className="mt-0.5 text-body-sm text-on-surface-variant tnum">{formatFullDateTime(event.occurredAtUtc)}</p>
                    <p className="mt-0.5 text-body-sm text-on-surface-variant">
                      By <UserName userId={event.actorId} fallback="" /> · <Target event={event} roles={identity.roles} />
                    </p>
                  </div>
                )}
              />
              <Pagination
                summary={data.length === 0 ? 'No more events' : `Events ${offset + 1}–${offset + data.length}`}
                hasPrevious={offset > 0}
                hasNext={data.length === PAGE_SIZE}
                onPrevious={() => setOffset(Math.max(0, offset - PAGE_SIZE))}
                onNext={() => setOffset(offset + PAGE_SIZE)}
                loading={events.isFetching}
              />
            </>
          )}
        </QueryView>
      </Card>
    </Page>
  );
}
