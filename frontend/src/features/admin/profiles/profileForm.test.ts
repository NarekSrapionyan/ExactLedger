import { describe, expect, it } from 'vitest';
import type { ProfileRequest } from '@/api/generated/model';
import { profileFormFrom, profileSchema, toProfileRequest } from './profileForm';

// The backend's DEMO-STANDARD-like profile (knowledge-configuration.md).
const content: ProfileRequest = {
  profileId: '0121dabf-0661-480c-a6d2-50b505a7e95f',
  version: 1,
  clientId: 'demo-client-1',
  corporateCode: 'DEMO-STANDARD',
  currency: 'USD',
  commissionRateUnits: 10_000_000,
  processorRateUnits: 2_900_000,
  processorFixed: { amount: '0.30', currency: 'USD' },
  processorFloor: { amount: '0.50', currency: 'USD' },
  processorCap: { amount: '5.00', currency: 'USD' },
  roundingMode: 'HalfEven',
  escrowRateUnits: 10_000_000,
  holdDays: 7,
  commissionAccountId: '10e31b89-58ae-d3bb-ef55-3f1a061d32f7',
  processorAccountId: '4dbf204a-03d6-9e42-b974-54fa668b1599',
  effectiveFrom: '2026-01-01T00:00:00+00:00',
  effectiveTo: '2027-01-01T00:00:00+00:00',
  sourceNote: 'Synthetic teaching profile.',
  isSynthetic: true,
  fixtures: [
    {
      note: 'USD 250.00 example',
      gross: { amount: '250.00', currency: 'USD' },
      share: { amount: '250.00', currency: 'USD' },
      expectedCommission: { amount: '25.00', currency: 'USD' },
      expectedProcessor: { amount: '5.00', currency: 'USD' },
      expectedEscrow: { amount: '25.00', currency: 'USD' },
      expectedPayable: { amount: '225.00', currency: 'USD' },
    },
  ],
};

describe('fee profile form', () => {
  it('round-trips saved content without changing any value', () => {
    const form = profileFormFrom(content, false);
    expect(profileSchema.safeParse(form).success).toBe(true);
    expect(toProfileRequest(form)).toEqual({ ...content, effectiveFrom: '2026-01-01T00:00:00Z', effectiveTo: '2027-01-01T00:00:00Z' });
  });

  it('starts a new version at version + 1, where the previous one ends', () => {
    const form = profileFormFrom(content, true);
    expect(form.version).toBe('2');
    expect(form.profileId).toBe(content.profileId);
    expect(form.effectiveFrom).toBe('2027-01-01T00:00');
    expect(form.effectiveTo).toBe('');
  });

  it('rejects KWD amounts entered with USD precision and hold days above 30', () => {
    const form = { ...profileFormFrom(content, false), currency: 'KWD' as const, holdDays: '31' };
    const paths = (profileSchema.safeParse(form).error?.issues ?? []).map((issue) => issue.path.join('.'));
    expect(paths).toContain('processorFixed');
    expect(paths).toContain('fixtures.0.gross');
    expect(paths).toContain('holdDays');
  });
});
