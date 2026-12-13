import { Link } from 'react-router';
import type { EscrowHoldResponse } from '@/api/generated/model';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { DataTable, type Column } from '@/components/ui/DataTable';
import { Money } from '@/components/ui/Money';
import { PartyLink } from '@/features/settlements/detail/PartyName';
import { settlementReference } from '@/features/settlements/reference';
import { formatDate } from '@/lib/format';
import { holdStatus, isDue, releaseDate } from './holdStatus';

function dateOf(hold: EscrowHoldResponse): string {
  const date = releaseDate(hold);
  return date ? formatDate(date) : '–';
}

interface EscrowTableProps {
  holds: readonly EscrowHoldResponse[];
  canRelease: boolean;
  /** Hide the payee column: a payee sees only their own holds. */
  ownHolds?: boolean;
  onRelease: (hold: EscrowHoldResponse) => void;
}

/** Escrow holds as a table (desktop) or cards (mobile). */
export function EscrowTable({ holds, canRelease, ownHolds = false, onRelease }: EscrowTableProps) {
  const reference = (hold: EscrowHoldResponse) => settlementReference({ id: hold.settlementId, tradeId: hold.tradeId ?? null });

  const columns: Column<EscrowHoldResponse>[] = [
    {
      key: 'amount',
      header: 'Amount',
      render: (hold) => (
        <Link to={`/escrow/holds/${hold.id}`} className="hover:underline" title="Open hold details">
          <Money value={hold.held} />
        </Link>
      ),
    },
    {
      key: 'settlement',
      header: 'Settlement',
      render: (hold) => (
        <Link to={`/settlements/${hold.settlementId}`} className="block max-w-[220px] truncate font-mono text-mono-md text-on-surface-variant hover:text-primary hover:underline" title={hold.settlementId}>
          {reference(hold)}
        </Link>
      ),
    },
    ...(ownHolds ? [] : [{ key: 'payee', header: 'Payee', render: (hold) => <PartyLink partyId={hold.partyId} /> } satisfies Column<EscrowHoldResponse>]),
    {
      key: 'status',
      header: 'Status',
      render: (hold) => {
        const status = holdStatus(hold);
        return <Badge tone={status.tone}>{status.label}</Badge>;
      },
    },
    {
      key: 'date',
      header: 'Release date',
      render: (hold) => <span className="tnum whitespace-nowrap text-on-surface-variant">{dateOf(hold)}</span>,
    },
    ...(canRelease
      ? [
          {
            key: 'action',
            header: <span className="sr-only">Action</span>,
            align: 'right',
            render: (hold) => (isDue(hold) ? <Button size="sm" variant="outline" onClick={() => onRelease(hold)}>Release</Button> : null),
          } satisfies Column<EscrowHoldResponse>,
        ]
      : []),
  ];

  return (
    <DataTable
      caption="Escrow holds"
      columns={columns}
      rows={holds}
      rowKey={(hold) => hold.id}
      renderMobile={(hold) => {
        const status = holdStatus(hold);
        return (
          <div className="flex items-start justify-between gap-3">
            <div className="min-w-0">
              <Link to={`/escrow/holds/${hold.id}`}><Money value={hold.held} size="title-md" /></Link>
              <Link to={`/settlements/${hold.settlementId}`} className="mt-0.5 block truncate font-mono text-mono-sm text-on-surface-variant">{reference(hold)}</Link>
              {releaseDate(hold) && <p className="tnum mt-0.5 text-body-sm text-on-surface-variant">{hold.state === 'Released' ? 'Released' : 'Release date'} {dateOf(hold)}</p>}
            </div>
            <div className="flex flex-col items-end gap-2">
              <Badge tone={status.tone}>{status.label}</Badge>
              {canRelease && isDue(hold) && <Button size="sm" variant="outline" onClick={() => onRelease(hold)}>Release</Button>}
            </div>
          </div>
        );
      }}
    />
  );
}
