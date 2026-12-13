import { describe, expect, it } from 'vitest';
import type { EscrowHoldResponse } from '@/api/generated/model';
import { holdStatus, releaseDate } from './holdStatus';

const NOW = Date.parse('2026-12-10T12:00:00Z');

function hold(id: string, state: string, dueAtUtc: string, releasedAtUtc?: string): EscrowHoldResponse {
  const money = { amount: '1.00', currency: 'USD' };
  return { id, settlementId: `s-${id}`, partyId: 'p', held: money, released: money, state, dueAtUtc, ...(releasedAtUtc ? { releasedAtUtc } : {}) };
}

const due = hold('due', 'Held', '2026-12-01T00:00:00Z');
const held = hold('held', 'Held', '2026-12-11T00:00:00Z');
const released = hold('released', 'Released', '2026-12-05T00:00:00Z', '2026-12-06T09:30:00Z');
const refunded = hold('refunded', 'Refunded', '2026-12-02T00:00:00Z');

describe('escrow hold status', () => {
  it('marks a held hold as due once its hold period has ended', () => {
    expect(holdStatus(due, NOW).label).toBe('Due');
    expect(holdStatus(held, NOW).label).toBe('Held');
    expect(holdStatus(released, NOW).label).toBe('Released');
    expect(holdStatus(refunded, NOW).label).toBe('Refunded');
  });

  it('shows when a hold was or can be released, and none for a refunded hold', () => {
    expect(releaseDate(held)).toBe('2026-12-11T00:00:00Z');
    expect(releaseDate(released)).toBe('2026-12-06T09:30:00Z');
    expect(releaseDate(refunded)).toBeNull();
  });
});
