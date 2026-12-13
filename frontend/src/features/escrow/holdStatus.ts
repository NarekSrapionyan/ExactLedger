import type { EscrowHoldResponse } from '@/api/generated/model';
import type { BadgeTone } from '@/components/ui/Badge';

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

export function matchesFilter(hold: EscrowHoldResponse, filter: HoldFilter, now: number = Date.now()): boolean {
  switch (filter) {
    case 'all':
      return true;
    case 'due':
      return isDue(hold, now);
    case 'held':
      return hold.state === 'Held' && !isDue(hold, now);
    case 'released':
      return hold.state === 'Released';
    case 'refunded':
      return hold.state === 'Refunded';
  }
}
