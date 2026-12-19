import { useQueries } from '@tanstack/react-query';
import { useListParties } from '@/api/generated/endpoints/configuration/configuration';
import { useReadFinancialReport } from '@/api/generated/endpoints/reports/reports';
import { partyNameQueryOptions } from '@/api/names';
import { usePermission } from '@/features/auth/authContext';
import { shortId } from '@/lib/format';

export interface PartyOption {
  id: string;
  label: string;
}

const byLabel = (a: PartyOption, b: PartyOption) => a.label.localeCompare(b.label);

/**
 * Suggestions for a party filter. Roles that may read participants list them; Finance operators
 * may not, so they get the parties that hold accounts in the account-balances report, named by
 * GET /v1/parties/names.
 */
export function usePartyOptions(enabled: boolean, currency: string): PartyOption[] {
  const canReadParties = usePermission('readConfiguration');
  const parties = useListParties({ limit: 100 }, { query: { enabled: enabled && canReadParties, staleTime: 5 * 60_000 } });
  const balances = useReadFinancialReport(
    'account-balances',
    { ...(currency ? { currency } : {}), limit: 1000 },
    { query: { enabled: enabled && !canReadParties, staleTime: 60_000 } },
  );
  const ids = canReadParties ? [] : [...new Set((balances.data?.rows ?? []).map((row) => row.partyId ?? '').filter(Boolean))];
  const names = useQueries({ queries: ids.map((id) => partyNameQueryOptions(id)) });
  if (canReadParties) {
    return (parties.data ?? []).map((party) => ({ id: party.id, label: party.name })).sort(byLabel);
  }
  return ids.map((id, index) => ({ id, label: names[index]?.data ?? `Party ${shortId(id)}` })).sort(byLabel);
}
