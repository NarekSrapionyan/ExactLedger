import { describe, expect, it } from 'vitest';
import { generateTradeId, loadTradeTerms, newTradeForm, saveTradeTerms, toTradeRequest, tradeSchema, type TradeForm } from './tradeForm';

const valid: TradeForm = {
  tradeId: 'T-1',
  occurredAt: '2026-06-01T00:00',
  currency: 'USD',
  gross: '250.00',
  regionCode: 'DEMO-NONE',
  profileId: 'e98bb9c3-7b4f-41d2-9e0e-542afc2cc9d1',
  corporateCode: 'WORKED-USD',
  beneficiaries: [
    { lineId: 'affiliate', partyId: '442d5ad4-508a-01b0-9c11-d73d65b18d1b', kind: 'Affiliate', weight: '', ratePercent: '3' },
    { lineId: 'seller', partyId: '7ea2f057-b0cb-4bfb-b8f7-ec3607a4485a', kind: 'Remainder', weight: '', ratePercent: '' },
  ],
};

const issues = (form: TradeForm) => (tradeSchema.safeParse(form).error?.issues ?? []).map((issue) => issue.path.join('.'));

describe('trade form', () => {
  it('builds the PRP worked-example request with rate units and an exact amount string', () => {
    expect(tradeSchema.safeParse(valid).success).toBe(true);
    const request = toTradeRequest(valid);
    expect(request.gross).toEqual({ amount: '250.00', currency: 'USD' });
    expect(request.occurredAt).toBe('2026-06-01T00:00:00Z');
    expect(request.beneficiaries).toEqual([
      { lineId: 'affiliate', partyId: '442d5ad4-508a-01b0-9c11-d73d65b18d1b', kind: 'Affiliate', weight: 0, rateUnits: 3_000_000 },
      { lineId: 'seller', partyId: '7ea2f057-b0cb-4bfb-b8f7-ec3607a4485a', kind: 'Remainder', weight: 0, rateUnits: 0 },
    ]);
  });

  it('rejects a gross with the wrong precision for the currency', () => {
    expect(issues({ ...valid, gross: '250' })).toContain('gross');
    expect(issues({ ...valid, currency: 'JPY', gross: '250.00' })).toContain('gross');
  });

  it('requires one pool shape: a single remainder or weighted shares', () => {
    const affiliatesOnly = { ...valid, beneficiaries: [valid.beneficiaries[0]!] };
    expect(issues(affiliatesOnly)).toContain('beneficiaries');
    const mixed = { ...valid, beneficiaries: [...valid.beneficiaries, { lineId: 'pool-b', partyId: valid.profileId, kind: 'Weight' as const, weight: '2', ratePercent: '' }] };
    expect(issues(mixed)).toContain('beneficiaries');
  });

  it('generates valid, timestamped trade IDs', () => {
    const id = generateTradeId(new Date('2026-12-07T14:25:30Z'));
    expect(id).toMatch(/^T-20261207-142530-[0-9A-F]{4}$/);
    expect(issues({ ...valid, tradeId: id })).not.toContain('tradeId');
  });

  it('remembers the last terms per client and prefills them', () => {
    saveTradeTerms('demo-client-1', valid);
    expect(loadTradeTerms('demo-client-1')).toEqual({ currency: 'USD', profileId: valid.profileId, corporateCode: 'WORKED-USD', regionCode: 'DEMO-NONE' });
    expect(loadTradeTerms('demo-client-2')).toBeNull();
    const prefilled = newTradeForm(loadTradeTerms('demo-client-1'));
    expect(prefilled.corporateCode).toBe('WORKED-USD');
    expect(prefilled.gross).toBe('');
  });

  it('requires unique line IDs and whole positive weights', () => {
    const lines: TradeForm['beneficiaries'] = [
      { lineId: 'a', partyId: valid.profileId, kind: 'Weight', weight: '0', ratePercent: '' },
      { lineId: 'a', partyId: valid.profileId, kind: 'Weight', weight: '1.5', ratePercent: '' },
    ];
    const found = issues({ ...valid, beneficiaries: lines });
    expect(found).toContain('beneficiaries.0.weight');
    expect(found).toContain('beneficiaries.1.lineId');
    expect(found).toContain('beneficiaries.1.weight');
  });
});
