import { useState } from 'react';
import { Link } from 'react-router';
import { useReadLedgerAccounts } from '@/api/generated/endpoints/ledger/ledger';
import type { AccountRegisterResponse } from '@/api/generated/model';
import { Badge } from '@/components/ui/Badge';
import { Card } from '@/components/ui/Card';
import { DataTable, type Column } from '@/components/ui/DataTable';
import { Field, Input, Select } from '@/components/ui/Field';
import { Money } from '@/components/ui/Money';
import { Pagination } from '@/components/ui/Pagination';
import { TableSkeleton } from '@/components/ui/Skeleton';
import { EmptyState, ErrorState } from '@/components/ui/States';
import { CURRENCIES } from '@/lib/money';
import { isValidPeriod, type RegisterFilter } from './registerFilter';

const PAGE_SIZE = 50;

const COLUMNS: Column<AccountRegisterResponse>[] = [
  {
    key: 'account',
    header: 'Account',
    render: (row) => (
      <Link
        to={`/ledger/accounts/${row.id}`}
        title={row.code}
        className="block max-w-[240px] font-mono text-mono-md text-primary hover:underline"
        onClick={(event) => event.stopPropagation()}
      >
        {/* Codes of registered parties embed their ID; let them wrap between the dotted parts. */}
        {row.code.split('.').map((part, index) => (
          <span key={index} className="break-all">{index > 0 && <>.<wbr /></>}{part}</span>
        ))}
      </Link>
    ),
  },
  {
    key: 'type',
    header: 'Type',
    render: (row) => (
      <span className="flex flex-col items-start gap-1">
        <Badge>{row.type}</Badge>
        <span className="whitespace-nowrap text-body-sm text-on-surface-variant">{row.normalSide}-normal</span>
      </span>
    ),
  },
  { key: 'opening', header: 'Opening', align: 'right', render: (row) => <Money value={row.openingBalance} size="body" tone="muted" /> },
  { key: 'debit', header: 'Debits', align: 'right', render: (row) => <Money value={row.debitTotal} size="body" /> },
  { key: 'credit', header: 'Credits', align: 'right', render: (row) => <Money value={row.creditTotal} size="body" /> },
  { key: 'closing', header: 'Closing', align: 'right', render: (row) => <Money value={row.closingBalance} size="body" /> },
];

function MobileRow({ row }: { row: AccountRegisterResponse }) {
  return (
    <Link to={`/ledger/accounts/${row.id}`} className="block px-5 py-4 hover:bg-surface-container-low">
      <span className="flex items-center justify-between gap-3">
        <span className="truncate font-mono text-mono-md text-primary">{row.code}</span>
        <Money value={row.closingBalance} size="body" />
      </span>
      <span className="mt-1 block text-body-sm text-on-surface-variant">
        {row.type} · opening <Money value={row.openingBalance} size="body" tone="muted" className="text-body-sm" />
      </span>
    </Link>
  );
}

/**
 * Account register (GET /v1/ledger/accounts, Finance and Auditor): each account's opening balance,
 * debits, credits and closing balance for an inclusive UTC period of posting dates. Balances are on
 * the account's normal side and come from the server. The page exports the same filter as CSV.
 */
export function AccountRegisterPanel({ value, onChange }: { value: RegisterFilter; onChange: (next: RegisterFilter) => void }) {
  const { currency, from, to } = value;
  const [offset, setOffset] = useState(0);
  const invalidPeriod = !isValidPeriod(value);
  const register = useReadLedgerAccounts(
    { ...(currency ? { currency } : {}), ...(from ? { from } : {}), ...(to ? { to } : {}), offset, limit: PAGE_SIZE },
    { query: { enabled: !invalidPeriod } },
  );
  const update = (change: Partial<RegisterFilter>) => {
    setOffset(0);
    onChange({ ...value, ...change });
  };
  const rows = register.data ?? [];

  return (
    <>
      <div className="mb-5 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <Field label="Currency">
          {({ id }) => (
            <Select id={id} value={currency} onChange={(event) => update({ currency: event.target.value })}>
              {CURRENCIES.map((code) => <option key={code} value={code}>{code} only</option>)}
              <option value="">All currencies</option>
            </Select>
          )}
        </Field>
        <Field label="From (UTC)" hint="Empty: from the first posting.">
          {({ id, describedBy }) => <Input id={id} aria-describedby={describedBy} type="date" value={from} max={to || undefined} onChange={(event) => update({ from: event.target.value })} />}
        </Field>
        <Field label="To (UTC, inclusive)" error={invalidPeriod ? 'Choose a date on or after the start.' : undefined}>
          {({ id, describedBy, invalid }) => (
            <Input id={id} aria-describedby={describedBy} invalid={invalid} type="date" value={to} min={from || undefined} onChange={(event) => update({ to: event.target.value })} />
          )}
        </Field>
      </div>
      <Card className="overflow-hidden">
        <h2 className="px-5 py-4 font-title text-title-lg text-on-surface">Accounts</h2>
        {invalidPeriod ? (
          <EmptyState icon="date_range" title="Check the period" description="The end date must be on or after the start date." />
        ) : register.isPending ? (
          <TableSkeleton columns={6} />
        ) : register.isError ? (
          <ErrorState error={register.error} onRetry={() => void register.refetch()} />
        ) : rows.length === 0 ? (
          <EmptyState icon="account_balance" title="No accounts for these filters" description="Change the currency to see more accounts." />
        ) : (
          <>
            <DataTable caption="Account register" columns={COLUMNS} rows={rows} rowKey={(row) => row.id} renderMobile={(row) => <MobileRow row={row} />} />
            <Pagination
              summary={`Accounts ${offset + 1}–${offset + rows.length}`}
              hasPrevious={offset > 0}
              hasNext={rows.length === PAGE_SIZE}
              onPrevious={() => setOffset(Math.max(0, offset - PAGE_SIZE))}
              onNext={() => setOffset(offset + PAGE_SIZE)}
              loading={register.isFetching}
            />
          </>
        )}
      </Card>
    </>
  );
}
