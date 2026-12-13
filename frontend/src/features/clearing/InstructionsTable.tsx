import { useState } from 'react';
import type { PayoutInstructionResponse } from '@/api/generated/model';
import { DataTable, type Column } from '@/components/ui/DataTable';
import { Mono } from '@/components/ui/Layout';
import { Money } from '@/components/ui/Money';
import { Pagination } from '@/components/ui/Pagination';
import { EmptyState } from '@/components/ui/States';
import { PartyName } from '@/features/settlements/detail/PartyName';
import { plural } from '@/lib/format';

const PAGE_SIZE = 10;

const COLUMNS: Column<PayoutInstructionResponse>[] = [
  { key: 'payee', header: 'Payee', render: (row) => <PartyName partyId={row.partyId} /> },
  { key: 'instruction', header: 'Instruction', render: (row) => <Mono>{row.reference}</Mono> },
  { key: 'amount', header: 'Amount', align: 'right', render: (row) => <Money value={row.amount} /> },
];

/** The batch's frozen payout instructions, ten per page. */
export function InstructionsTable({ instructions }: { instructions: readonly PayoutInstructionResponse[] }) {
  const [page, setPage] = useState(0);
  if (instructions.length === 0) {
    return <EmptyState icon="payments" title="No payout instructions" description="This batch only packages ledger entries; no payee has a positive payable in it." className="py-8" />;
  }
  const start = page * PAGE_SIZE;
  const rows = instructions.slice(start, start + PAGE_SIZE);
  return (
    <>
      <DataTable
        caption="Payout instructions"
        columns={COLUMNS}
        rows={rows}
        rowKey={(row) => row.id}
        renderMobile={(row) => (
          <div className="flex items-center justify-between gap-3">
            <div className="min-w-0">
              <p className="font-label text-label-lg"><PartyName partyId={row.partyId} /></p>
              <Mono className="text-on-surface-variant">{row.reference}</Mono>
            </div>
            <Money value={row.amount} />
          </div>
        )}
      />
      <Pagination
        summary={`Showing ${start + 1}–${start + rows.length} of ${plural(instructions.length, 'instruction')}`}
        hasPrevious={page > 0}
        hasNext={start + PAGE_SIZE < instructions.length}
        onPrevious={() => setPage(page - 1)}
        onNext={() => setPage(page + 1)}
      />
    </>
  );
}
