import { describe, expect, it } from 'vitest';
import type { EscrowHoldResponse } from '@/api/generated/model';
import { holdStatus, matchesFilter } from './holdStatus';
import { compareByAttention } from './useEscrowHolds';

const NOW = Date.parse('2026-12-10T12:00:00Z');

function hold(id: string, state: string, dueAtUtc: string): EscrowHoldResponse {
  const money = { amount: '1.00', currency: 'USD' };
  return { id, settlementId: `s-${id}`, partyId: 'p', held: money, released: money, state, dueAtUtc };
}

const dueOld = hold('due-old', 'Held', '2026-12-01T00:00:00Z');
const dueNew = hold('due-new', 'Held', '2026-12-09T00:00:00Z');
const heldSoon = hold('held-soon', 'Held', '2026-12-11T00:00:00Z');
const heldLater = hold('held-later', 'Held', '2026-12-20T00:00:00Z');
const releasedOld = hold('released-old', 'Released', '2026-11-20T00:00:00Z');
const releasedNew = hold('released-new', 'Released', '2026-12-05T00:00:00Z');
const refunded = hold('refunded', 'Refunded', '2026-12-02T00:00:00Z');

describe('escrow hold order', () => {
  it('lists due holds first (oldest due first), then held holds by release date, then the rest newest first', () => {
    const shuffled = [releasedOld, heldLater, refunded, dueNew, releasedNew, heldSoon, dueOld];
    const ordered = shuffled.sort((a, b) => compareByAttention(a, b, NOW)).map((item) => item.id);

    expect(ordered).toEqual(['due-old', 'due-new', 'held-soon', 'held-later', 'released-new', 'refunded', 'released-old']);
  });
});

describe('escrow hold status', () => {
  it('marks a held hold as due once its hold period has ended', () => {
    expect(holdStatus(dueOld, NOW).label).toBe('Due');
    expect(holdStatus(heldSoon, NOW).label).toBe('Held');
    expect(holdStatus(releasedNew, NOW).label).toBe('Released');
    expect(holdStatus(refunded, NOW).label).toBe('Refunded');
  });

  it('puts every hold in exactly one status tab besides "All"', () => {
    const all = [dueOld, heldSoon, releasedNew, refunded];
    for (const item of all) {
      const tabs = (['due', 'held', 'released', 'refunded'] as const).filter((filter) => matchesFilter(item, filter, NOW));
      expect(tabs).toHaveLength(1);
      expect(matchesFilter(item, 'all', NOW)).toBe(true);
    }
  });
});
