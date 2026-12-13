import { useQueries, useQuery } from '@tanstack/react-query';
import { listEscrow } from '@/api/generated/endpoints/escrow/escrow';
import { getReadSettlementQueryOptions } from '@/api/generated/endpoints/settlements/settlements';
import type { EscrowHoldResponse } from '@/api/generated/model';
import { isFullSettlement } from '@/api/settlement';
import { isDue } from './holdStatus';

/** The API's maximum page size for GET /v1/escrow. */
const PAGE_SIZE = 100;
/** Upper bound for one read, so a very large ledger cannot stall the page. */
const MAX_PAGES = 10;

export interface EscrowHoldList {
  holds: EscrowHoldResponse[];
  /** True when more holds exist than were read (more than MAX_PAGES × PAGE_SIZE). */
  truncated: boolean;
}

async function readAllHolds(signal: AbortSignal): Promise<EscrowHoldList> {
  const holds: EscrowHoldResponse[] = [];
  for (let page = 0; page < MAX_PAGES; page += 1) {
    // Pages depend on each other: a short page means there is nothing more to read.
    const batch = await listEscrow({ offset: page * PAGE_SIZE, limit: PAGE_SIZE }, signal);
    holds.push(...batch);
    if (batch.length < PAGE_SIZE) {
      return { holds, truncated: false };
    }
  }
  return { holds, truncated: true };
}

/**
 * Every escrow hold the identity may read (GET /v1/escrow): all holds for finance operators and
 * auditors, only their own for a payee. The status tabs, the sidebar badge and the overview share
 * this one cached read.
 */
export function useEscrowHolds(enabled = true) {
  return useQuery({
    queryKey: ['/v1/escrow', 'all'],
    queryFn: ({ signal }) => readAllHolds(signal),
    enabled,
    staleTime: 30_000,
  });
}

/** Due holds first (oldest due first), then held holds by release date, then the rest newest first. */
export function compareByAttention(a: EscrowHoldResponse, b: EscrowHoldResponse, now: number = Date.now()): number {
  const rank = (hold: EscrowHoldResponse) => (isDue(hold, now) ? 0 : hold.state === 'Held' ? 1 : 2);
  const difference = rank(a) - rank(b);
  if (difference !== 0) {
    return difference;
  }
  const byDue = Date.parse(a.dueAtUtc) - Date.parse(b.dueAtUtc);
  return rank(a) === 2 ? -byDue : byDue;
}

/**
 * Trade IDs of the given settlements, for the readable references in the hold table. Payees read
 * their own view of a settlement, which has no trade ID; those rows keep the short settlement ID.
 */
export function useTradeIds(settlementIds: readonly string[]): ReadonlyMap<string, string | null> {
  const unique = [...new Set(settlementIds)];
  const results = useQueries({
    queries: unique.map((id) => getReadSettlementQueryOptions(id, { query: { staleTime: 5 * 60_000 } })),
  });
  return new Map(unique.map((id, index) => {
    const data = results[index]?.data;
    return [id, data && isFullSettlement(data) ? data.input.tradeId : null];
  }));
}
