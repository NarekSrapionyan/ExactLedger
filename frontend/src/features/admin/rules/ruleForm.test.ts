import { describe, expect, it } from 'vitest';
import type { RuleRequest } from '@/api/generated/model';
import { ruleFormFrom, ruleSchema, toRuleRequest } from './ruleForm';

// A published regional rule whose period ends on a whole second, as the mobile app creates them.
const content: RuleRequest = {
  ruleId: '6f0c1d2e-3a4b-4c5d-8e9f-0a1b2c3d4e5f',
  version: 3,
  regionCode: 'US-CA',
  deductionTypeCode: 'SALES_TAX',
  calculationBase: 'Gross',
  rateUnits: 7_250_000,
  sequence: 1,
  beneficiaryAccountId: '25fc30ad-1111-4222-8333-944455556666',
  currency: 'USD',
  roundingMode: 'HalfEven',
  effectiveFrom: '2026-03-01T06:00:05+00:00',
  effectiveTo: '2026-09-01T17:45:59+00:00',
  sourceNote: 'Synthetic teaching rule.',
  isSynthetic: true,
  fixtures: [{ note: 'USD 100.00 example', gross: { amount: '100.00', currency: 'USD' }, expectedDeduction: { amount: '7.25', currency: 'USD' } }],
};

describe('regional rule form', () => {
  it('starts a replacement version exactly where the previous one ends, seconds included', () => {
    const form = { ...ruleFormFrom(content, true), effectiveTo: '2027-01-01T00:00' };

    expect(form.version).toBe('4');
    expect(ruleSchema.safeParse(form).success).toBe(true);
    expect(toRuleRequest(form).effectiveFrom).toBe('2026-09-01T17:45:59+00:00');
  });

  it('round-trips a saved period without moving either boundary', () => {
    expect(toRuleRequest(ruleFormFrom(content, false))).toEqual(content);
  });

  it('continues a rule whose end has microseconds, sending the exact server boundary', () => {
    const previous = { ...content, effectiveTo: '2026-09-01T17:45:59.123456+00:00' };
    const form = { ...ruleFormFrom(previous, true), effectiveTo: '2027-01-01T00:00' };

    expect(ruleSchema.safeParse(form).success).toBe(true);
    expect(toRuleRequest(form).effectiveFrom).toBe('2026-09-01T17:45:59.123456+00:00');
  });

  it('round-trips a rule draft whose boundaries have microseconds', () => {
    const draft = { ...content, effectiveFrom: '2026-03-01T06:00:05.654321+00:00', effectiveTo: '2026-09-01T17:45:59.123456+00:00' };
    const form = ruleFormFrom(draft, false);

    expect(ruleSchema.safeParse(form).success).toBe(true);
    expect(toRuleRequest(form)).toEqual(draft);
  });
});
