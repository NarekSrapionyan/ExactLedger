import { useListParties } from '@/api/generated/endpoints/configuration/configuration';
import { useReadFinancialReport } from '@/api/generated/endpoints/reports/reports';
import { usePermission } from '@/features/auth/authContext';
import { shortId } from '@/lib/format';

export interface PartyOption {
  id: string;
  label: string;
}

/**
 * Suggestions for a party filter. Roles that may read participants get their names; Finance
 * operators may not, so they get the parties that hold accounts in the account-balances report,
 * shown by short ID.
 */
export function usePartyOptions(enabled: boolean, currency: string): PartyOption[] {
  const canReadParties = usePermission('readConfiguration');
  const parties = useListParties({ limit: 100 }, { query: { enabled: enabled && canReadParties, staleTime: 5 * 60_000 } });
  const balances = useReadFinancialReport(
    'account-balances',
    { ...(currency ? { currency } : {}), limit: 1000 },
    { query: { enabled: enabled && !canReadParties, staleTime: 60_000 } },
  );
  if (canReadParties) {
    return (parties.data ?? []).map((party) => ({ id: party.id, label: party.name })).sort((a, b) => a.label.localeCompare(b.label));
  }
  const ids = new Set((balances.data?.rows ?? []).map((row) => row.partyId ?? '').filter(Boolean));
  return [...ids].map((id) => ({ id, label: `Party ${shortId(id)}` }));
}
