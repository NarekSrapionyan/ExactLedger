import { useQuery } from '@tanstack/react-query';
import { listConfigurationAccounts } from '@/api/generated/endpoints/configuration/configuration';
import type { ProvisionedAccountResponse } from '@/api/generated/model';

const PAGE = 100;
const MAX_PAGES = 30;

/**
 * Every ledger account of a currency, for account pickers. The lookup pages at most 100 rows, so
 * this reads page after page until a short page.
 */
export function useCurrencyAccounts(currency: string) {
  return useQuery({
    queryKey: ['all-accounts', currency],
    enabled: currency !== '',
    staleTime: 60_000,
    queryFn: async ({ signal }) => {
      const all: ProvisionedAccountResponse[] = [];
      for (let page = 0; page < MAX_PAGES; page++) {
        const rows = await listConfigurationAccounts({ currency, offset: page * PAGE, limit: PAGE }, signal);
        all.push(...rows);
        if (rows.length < PAGE) break;
      }
      return all;
    },
  });
}

/** Accounts a profile or rule may book to: commission → Revenue; processor and rule beneficiary → Payable. */
export function accountsOfType(accounts: readonly ProvisionedAccountResponse[] | undefined, type: 'Revenue' | 'Payable'): ProvisionedAccountResponse[] {
  return (accounts ?? []).filter((account) => account.type === type && account.status === 'Active').sort((a, b) => a.code.localeCompare(b.code));
}
