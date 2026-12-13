import { useState } from 'react';
import { useNavigate } from 'react-router';
import { useListParties } from '@/api/generated/endpoints/configuration/configuration';
import type { RegisteredPartyResponse } from '@/api/generated/model';
import { QueryView } from '@/components/QueryView';
import { Badge } from '@/components/ui/Badge';
import { Card, CardHeader } from '@/components/ui/Card';
import { DataTable, type Column } from '@/components/ui/DataTable';
import { Mono } from '@/components/ui/Layout';
import { Pagination } from '@/components/ui/Pagination';
import { EmptyState } from '@/components/ui/States';
import { shortId } from '@/lib/format';
import { RegisterParticipantCard } from './RegisterParticipantCard';

const PAGE_SIZE = 20;

const COLUMNS: Column<RegisteredPartyResponse>[] = [
  { key: 'name', header: 'Participant', render: (party) => <span className="font-label text-label-lg">{party.name}</span> },
  { key: 'status', header: 'Status', render: (party) => <Badge tone={party.status === 'Active' ? 'success' : 'neutral'}>{party.status}</Badge> },
  { key: 'payout', header: 'Payouts', render: (party) => (party.payoutEligible ? <Badge tone="success">Eligible</Badge> : <Badge>Not paid out</Badge>) },
  { key: 'id', header: 'Party ID', render: (party) => <Mono title={party.id}>{shortId(party.id)}</Mono> },
];

/** Participant registration and the list of registered participants with their ledger accounts. */
export function ParticipantsSection({ canManage }: { canManage: boolean }) {
  const [offset, setOffset] = useState(0);
  const navigate = useNavigate();
  const parties = useListParties({ offset, limit: PAGE_SIZE });

  return (
    <div className="grid grid-cols-12 gap-5">
      {canManage && (
        <div className="col-span-12 xl:col-span-5">
          <RegisterParticipantCard />
        </div>
      )}
      <div className={canManage ? 'col-span-12 xl:col-span-7' : 'col-span-12'}>
        <Card className="overflow-hidden">
          <CardHeader title="Participants" description="Open a participant to see its accounts, payout eligibility and reports." />
          <QueryView
            query={parties}
            isEmpty={(data) => data.length === 0 && offset === 0}
            empty={<EmptyState icon="group" title="No participants yet" description="Registered sellers, affiliates and processors appear here." />}
          >
            {(data) => (
              <>
                <DataTable
                  caption="Participants"
                  columns={COLUMNS}
                  rows={data}
                  rowKey={(party) => party.id}
                  onRowClick={(party) => void navigate(`/admin/participants/${party.id}`)}
                  renderMobile={(party) => (
                    <div className="flex items-center justify-between gap-3">
                      <div className="min-w-0">
                        <p className="truncate font-label text-label-lg">{party.name}</p>
                        <Mono className="text-on-surface-variant">{shortId(party.id)}</Mono>
                      </div>
                      <Badge tone={party.payoutEligible ? 'success' : 'neutral'}>{party.payoutEligible ? 'Eligible' : 'Not paid out'}</Badge>
                    </div>
                  )}
                />
                <Pagination
                  summary={data.length === 0 ? 'No more participants' : `Participants ${offset + 1}–${offset + data.length}`}
                  hasPrevious={offset > 0}
                  hasNext={data.length === PAGE_SIZE}
                  onPrevious={() => setOffset(Math.max(0, offset - PAGE_SIZE))}
                  onNext={() => setOffset(offset + PAGE_SIZE)}
                  loading={parties.isFetching}
                />
              </>
            )}
          </QueryView>
        </Card>
      </div>
    </div>
  );
}
