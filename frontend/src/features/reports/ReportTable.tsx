import { Link } from 'react-router';
import type { ReportResponseRowsItem } from '@/api/generated/model';
import { Badge } from '@/components/ui/Badge';
import { DataTable, type Column } from '@/components/ui/DataTable';
import { Mono } from '@/components/ui/Layout';
import { usePermission } from '@/features/auth/authContext';
import { PartyLink } from '@/features/settlements/detail/PartyName';
import { cn } from '@/lib/cn';
import { formatDate, formatDateTime, shortId } from '@/lib/format';
import { formatMoney, isNegativeAmount } from '@/lib/money';
import { ID_COLUMNS, MONEY_COLUMNS, TIME_COLUMNS } from './reportData';
import { columnLabel } from './reportKinds';

interface Links {
  account: boolean;
  batch: boolean;
}

/** Where an identifier cell leads, when the role can open that page. */
function linkFor(column: string, value: string, row: ReportResponseRowsItem, links: Links): string | null {
  if (column === 'accountId' && links.account) return `/ledger/accounts/${value}${row.partyId ? `?partyId=${row.partyId}` : ''}`;
  if (column === 'batchId' && links.batch) return `/clearing/${value}`;
  return null;
}

function Cell({ column, row, links }: { column: string; row: ReportResponseRowsItem; links: Links }) {
  const value = row[column] ?? '';
  if (value === '') return <span className="text-on-surface-variant">–</span>;
  if (MONEY_COLUMNS.has(column)) {
    const currency = row.currency ?? '';
    return <span className={cn('tnum whitespace-nowrap', isNegativeAmount(value) && 'text-error')}>{currency ? formatMoney(value, currency) : value}</span>;
  }
  if (column === 'partyId') return <span className="block max-w-[150px] truncate"><PartyLink partyId={value} /></span>;
  if (ID_COLUMNS.has(column)) {
    const to = linkFor(column, value, row, links);
    return to ? (
      <Link to={to} title={value} className="whitespace-nowrap font-mono text-mono-md text-primary hover:underline">{shortId(value)}</Link>
    ) : (
      <Mono title={value}>{shortId(value)}</Mono>
    );
  }
  if (TIME_COLUMNS.has(column)) return <span className="tnum whitespace-nowrap">{column === 'businessDate' ? formatDate(value) : formatDateTime(value)}</span>;
  if (column === 'isReconciled') return <Badge tone={value === 'true' ? 'success' : 'error'}>{value === 'true' ? 'Reconciled' : 'Not reconciled'}</Badge>;
  if (column === 'state') return <Badge>{value}</Badge>;
  if (column === 'reference') return <Mono title={value} className="block max-w-[260px] truncate">{value}</Mono>;
  return <span className="whitespace-nowrap">{value}</span>;
}

/** A report page rendered from the API's own column list; every cell is the backend's exact string. */
export function ReportTable({ columns, rows }: { columns: readonly string[]; rows: readonly ReportResponseRowsItem[] }) {
  const links: Links = {
    account: usePermission('readLedger'),
    batch: usePermission('runClearing'),
  };
  const definitions: Column<ReportResponseRowsItem>[] = columns.map((column) => ({
    key: column,
    header: columnLabel(column),
    align: MONEY_COLUMNS.has(column) ? 'right' : 'left',
    render: (row) => <Cell column={column} row={row} links={links} />,
  }));
  return <DataTable caption="Report rows" columns={definitions} rows={rows} rowKey={(row) => JSON.stringify(row)} />;
}
