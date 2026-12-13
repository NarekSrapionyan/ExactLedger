import { useNavigate } from 'react-router';
import type { OwnAllocationResponse, SettlementListItemResponse } from '@/api/generated/model';
import { DataTable, type Column } from '@/components/ui/DataTable';
import { Mono } from '@/components/ui/Layout';
import { Money } from '@/components/ui/Money';
import { formatDateTime } from '@/lib/format';
import { settlementReference } from './reference';

function component(allocations: readonly OwnAllocationResponse[] | null | undefined, name: string) {
  return allocations?.find((allocation) => allocation.component === name)?.amount;
}

const FULL_COLUMNS: Column<SettlementListItemResponse>[] = [
  {
    key: 'reference',
    header: 'Reference',
    render: (row) => (
      <Mono title={row.tradeId ?? row.id} className="block max-w-[220px] truncate text-on-surface group-hover:text-primary">
        {settlementReference(row)}
      </Mono>
    ),
  },
  { key: 'client', header: 'Client', render: (row) => <span className="whitespace-nowrap">{row.clientId ?? '—'}</span> },
  { key: 'posted', header: 'Posted', render: (row) => <span className="tnum whitespace-nowrap text-on-surface-variant">{formatDateTime(row.postedAtUtc)}</span> },
  { key: 'amount', header: 'Amount', align: 'right', render: (row) => (row.gross ? <Money value={row.gross} /> : '—') },
];

const PAYEE_COLUMNS: Column<SettlementListItemResponse>[] = [
  { key: 'reference', header: 'Settlement', render: (row) => <Mono className="text-on-surface group-hover:text-primary">{settlementReference(row)}</Mono> },
  { key: 'posted', header: 'Posted', render: (row) => <span className="tnum whitespace-nowrap text-on-surface-variant">{formatDateTime(row.postedAtUtc)}</span> },
  {
    key: 'payable',
    header: 'Payable to you',
    align: 'right',
    render: (row) => {
      const value = component(row.allocations, 'Payable');
      return value ? <Money value={value} tone="success" /> : '—';
    },
  },
  {
    key: 'escrow',
    header: 'Held in escrow',
    align: 'right',
    render: (row) => {
      const value = component(row.allocations, 'Escrow');
      return value ? <Money value={value} tone="warning" /> : '—';
    },
  },
];

/**
 * Settlement summaries. Full readers see trade, client and gross; a Payee sees only its own
 * allocation (the API omits gross, client and other parties for payees).
 */
export function SettlementTable({ items, payeeView }: { items: readonly SettlementListItemResponse[]; payeeView: boolean }) {
  const navigate = useNavigate();
  return (
    <DataTable
      caption="Settlements"
      columns={payeeView ? PAYEE_COLUMNS : FULL_COLUMNS}
      rows={items}
      rowKey={(row) => row.id}
      onRowClick={(row) => void navigate(`/settlements/${row.id}`)}
      renderMobile={(row) => (
        <div className="flex items-center justify-between gap-3">
          <div className="min-w-0">
            <Mono className="block truncate text-on-surface">{settlementReference(row)}</Mono>
            <p className="mt-0.5 text-body-sm text-on-surface-variant tnum">
              {formatDateTime(row.postedAtUtc)}
              {row.clientId ? ` · ${row.clientId}` : ''}
            </p>
          </div>
          {payeeView ? (
            <MoneyOrDash value={component(row.allocations, 'Payable')} />
          ) : (
            <MoneyOrDash value={row.gross ?? undefined} />
          )}
        </div>
      )}
    />
  );
}

function MoneyOrDash({ value }: { value: { amount: string; currency: string } | undefined }) {
  return value ? <Money value={value} /> : <span className="text-on-surface-variant">—</span>;
}
