import { useCountEscrow } from '@/api/generated/endpoints/escrow/escrow';
import type { EscrowCounts } from '@/api/generated/model';
import type { HoldFilter } from './holdStatus';

export type HoldCounts = Record<HoldFilter, number>;

function toCounts(counts: EscrowCounts): HoldCounts {
  return {
    all: Number(counts.total),
    due: Number(counts.due),
    held: Number(counts.held),
    released: Number(counts.released),
    refunded: Number(counts.refunded),
  };
}

/**
 * Hold counts per status (GET /v1/escrow/counts), optionally for one currency; a payee gets
 * only their own. The status tabs, the sidebar badge and the overview share it.
 */
export function useEscrowCounts(currency?: string, enabled = true) {
  return useCountEscrow(currency ? { currency } : undefined, { query: { enabled, staleTime: 30_000, select: toCounts } });
}
