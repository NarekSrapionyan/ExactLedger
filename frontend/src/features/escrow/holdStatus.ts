import type { EscrowHoldResponse } from '@/api/generated/model';
import type { BadgeTone } from '@/components/ui/Badge';

/** The status tabs; each matches the API's `state` filter, and "held" includes due holds. */
export type HoldFilter = 'all' | 'due' | 'held' | 'released' | 'refunded';

/** A held hold is due once its hold period has ended (dueAtUtc ≤ now); the backend rejects earlier releases. */
export function isDue(hold: EscrowHoldResponse, now: number = Date.now()): boolean {
  return hold.state === 'Held' && Date.parse(hold.dueAtUtc) <= now;
}

export function holdStatus(hold: EscrowHoldResponse, now: number = Date.now()): { label: string; tone: BadgeTone } {
  if (hold.state === 'Released') return { label: 'Released', tone: 'success' };
  if (hold.state === 'Refunded') return { label: 'Refunded', tone: 'neutral' };
  if (isDue(hold, now)) return { label: 'Due', tone: 'warning' };
  return { label: 'Held', tone: 'primary' };
}

/**
 * The date a hold was released, or for a held hold the date it can be released; a refunded hold
 * is never released (null).
 */
export function releaseDate(hold: EscrowHoldResponse): string | null {
  if (hold.state === 'Released') return hold.releasedAtUtc ?? null;
  if (hold.state === 'Refunded') return null;
  return hold.dueAtUtc;
}
