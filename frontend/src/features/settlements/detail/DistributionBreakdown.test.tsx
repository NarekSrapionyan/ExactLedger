import { screen, within } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import type { FullSettlementResponse } from '@/api/generated/model';
import { renderWithProviders, sessionFor } from '@/test/render';
import { DistributionBreakdown } from './DistributionBreakdown';

const usd = (amount: string) => ({ amount, currency: 'USD' });
const step = (name: string, result: string, extra: Partial<FullSettlementResponse['trace'][number]> = {}) => ({
  step: name, partyId: null, lineId: null, base: usd('250.00'), result: usd(result), rateUnits: null, numerator: null,
  denominator: null, roundingMode: null, weight: null, quotient: null, remainder: null, tieBreakOrder: null, ...extra,
});

// A finance view of a real API response shape (PRP §5.4 with a 3% affiliate).
const settlement = {
  id: 'f80542f8-14ba-49b1-b13a-c47e317c8e56',
  journalEntryId: 'a1b2c3d4-0000-0000-0000-000000000000',
  postedAtUtc: '2026-11-28T13:59:37+00:00',
  clientId: 'demo-client-1',
  input: {
    tradeId: 'T-1', occurredAt: '2026-11-28T13:59:37+00:00', currency: 'USD', gross: usd('250.00'), regionCode: 'DEMO-NONE',
    profileId: 'e98bb9c3-7b4f-41d2-9e0e-542afc2cc9d1', corporateCode: 'WORKED-USD',
    beneficiaries: [
      { lineId: 'affiliate', partyId: '442d5ad4-508a-01b0-9c11-d73d65b18d1b', kind: 'Affiliate', weight: 0, rateUnits: 3_000_000 },
      { lineId: 'seller', partyId: '7ea2f057-b0cb-4bfb-b8f7-ec3607a4485a', kind: 'Remainder', weight: 0, rateUnits: 0 },
    ],
  },
  snapshot: { profile: { content: { holdDays: 7 } } },
  allocations: [],
  trace: [
    step('regional.none', '0.00'),
    step('processor.percentage', '7.25', { rateUnits: 2_900_000, roundingMode: 'HalfEven' }),
    step('processor.final', '7.55'),
    step('commission', '30.00', { rateUnits: 12_000_000, roundingMode: 'HalfEven' }),
    step('affiliate', '7.50', { lineId: 'affiliate', rateUnits: 3_000_000 }),
    step('pool.remainder', '204.95', { lineId: 'seller', base: usd('204.95') }),
    step('escrow', '20.50', { lineId: 'seller', base: usd('204.95'), rateUnits: 10_000_000 }),
    step('payable', '184.45', { lineId: 'seller', base: usd('204.95') }),
  ],
  resultHash: 'hash',
} as unknown as FullSettlementResponse;

describe('DistributionBreakdown', () => {
  it('shows the worked example exactly as the backend calculated it', () => {
    renderWithProviders(<DistributionBreakdown settlement={settlement} />, { auth: { session: sessionFor(['FinanceOperator']) } });

    expect(screen.getByText('USD 250.00')).toBeInTheDocument();
    expect(screen.getByText('– USD 7.55')).toBeInTheDocument();
    expect(screen.getByText('– USD 30.00')).toBeInTheDocument();
    expect(screen.getByText('USD 7.50')).toBeInTheDocument();
    expect(screen.getByText('USD 204.95')).toBeInTheDocument();
    expect(screen.getByText('USD 20.50')).toBeInTheDocument();
    expect(screen.getByText('USD 184.45')).toBeInTheDocument();
  });

  it('nests escrow and payable under the seller allocation with the hold terms', () => {
    renderWithProviders(<DistributionBreakdown settlement={settlement} />, { auth: { session: sessionFor(['FinanceOperator']) } });

    const seller = screen.getByText('Seller allocation').closest('div.rounded-md');
    expect(seller).not.toBeNull();
    const card = within(seller as HTMLElement);
    expect(card.getByText(/Held in escrow \(10\.00% · 7-day hold\)/)).toBeInTheDocument();
    expect(card.getByText('Payable to seller')).toBeInTheDocument();
    // Finance cannot read party names, so the short party ID is shown.
    expect(card.getByText('Party 7ea2f057')).toBeInTheDocument();
  });
});
