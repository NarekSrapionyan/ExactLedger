import { Link } from 'react-router';
import { useListConfigurationAccounts } from '@/api/generated/endpoints/configuration/configuration';
import { Badge } from '@/components/ui/Badge';
import { Mono } from '@/components/ui/Layout';
import { TableSkeleton } from '@/components/ui/Skeleton';
import { EmptyState, ErrorState } from '@/components/ui/States';
import { usePermission } from '@/features/auth/authContext';

/**
 * A participant's ledger accounts ("Account mapping"), one payable and one escrow per currency.
 * Roles that can read the ledger open an account's balance from here.
 */
export function AccountList({ partyId }: { partyId: string }) {
  const accounts = useListConfigurationAccounts({ partyId, limit: 100 });
  const canReadLedger = usePermission('readLedger');
  if (accounts.isPending) return <TableSkeleton rows={3} columns={3} />;
  if (accounts.isError) return <ErrorState error={accounts.error} onRetry={() => void accounts.refetch()} />;
  if (accounts.data.length === 0) return <EmptyState icon="account_tree" title="No accounts" className="py-6" />;
  const sorted = [...accounts.data].sort((a, b) => a.currency.localeCompare(b.currency) || a.type.localeCompare(b.type));
  return (
    <ul className="divide-y divide-outline-variant rounded-md bg-surface-container-low">
      {sorted.map((account) => (
        <li key={account.id} className="flex flex-wrap items-center justify-between gap-2 px-4 py-2.5">
          {canReadLedger ? (
            <Link to={`/ledger/accounts/${account.id}?partyId=${partyId}`} className="font-mono text-mono-md text-primary hover:underline">{account.code}</Link>
          ) : (
            <Mono className="text-on-surface-variant">{account.code}</Mono>
          )}
          <span className="flex items-center gap-2">
            <Badge>{account.type}</Badge>
            <Badge tone={account.status === 'Active' ? 'success' : 'neutral'}>{account.status}</Badge>
          </span>
        </li>
      ))}
    </ul>
  );
}
