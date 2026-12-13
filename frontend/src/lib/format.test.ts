import { describe, expect, it } from 'vitest';
import { formatDate, formatDateTime, formatFullDateTime, formatRateUnits, formatRelative, initials, monthStartUtc, percentToRateUnits, rateUnitsToPercent, sentenceCase, shortId, todayUtc } from './format';

describe('rates (percent × 1,000,000)', () => {
  it('formats rate units with at least two decimals', () => {
    expect(formatRateUnits(2_900_000)).toBe('2.90%');
    expect(formatRateUnits(12_000_000)).toBe('12.00%');
    expect(formatRateUnits('10000000')).toBe('10.00%');
    expect(formatRateUnits(2_500)).toBe('0.0025%');
    expect(formatRateUnits(0)).toBe('0.00%');
    expect(formatRateUnits(100_000_000)).toBe('100.00%');
  });

  it('parses typed percentages exactly, like the backend PercentageText', () => {
    expect(percentToRateUnits('2.9')).toBe(2_900_000);
    expect(percentToRateUnits('12')).toBe(12_000_000);
    expect(percentToRateUnits('0.000001')).toBe(1);
    expect(percentToRateUnits('100')).toBe(100_000_000);
    expect(percentToRateUnits('100.1')).toBeNull();
    expect(percentToRateUnits('1.0000001')).toBeNull();
    expect(percentToRateUnits('-1')).toBeNull();
    expect(percentToRateUnits('01')).toBeNull();
  });

  it('round-trips rate units through the editable form', () => {
    for (const units of [0, 1, 2_900_000, 12_000_000, 100_000_000]) {
      expect(percentToRateUnits(rateUnitsToPercent(units))).toBe(units);
    }
  });
});

describe('dates in UTC', () => {
  it('formats timestamps in UTC regardless of the browser zone', () => {
    expect(formatDateTime('2026-11-29T07:42:18+00:00')).toBe('Nov 29, 07:42 UTC');
    expect(formatFullDateTime('2026-11-29T07:42:18Z')).toBe('Nov 29, 2026 · 07:42:18 UTC');
    expect(formatDate('2026-11-29')).toBe('Nov 29, 2026');
  });

  it('describes the distance to a due date or expiry', () => {
    const now = Date.parse('2026-12-05T12:00:00Z');
    expect(formatRelative('2026-12-08T12:00:00Z', now)).toBe('in 3 days');
    expect(formatRelative('2026-12-05T10:00:00Z', now)).toBe('2 hours ago');
    expect(formatRelative('2026-12-05T12:01:00Z', now)).toBe('in 1 minute');
    expect(formatRelative('2026-12-05T12:00:10Z', now)).toBe('just now');
  });

  it('derives today and the month start in UTC', () => {
    const now = new Date('2026-12-05T23:30:00Z');
    expect(todayUtc(now)).toBe('2026-12-05');
    expect(monthStartUtc(now)).toBe('2026-12-01');
  });
});

describe('identifiers and labels', () => {
  it('shortens IDs and builds initials', () => {
    expect(shortId('7ea2f057-b0cb-4bfb-b8f7-ec3607a4485a')).toBe('7ea2f057');
    expect(initials('payee-seller-1')).toBe('PS');
    expect(initials('finance')).toBe('FI');
  });

  it('turns API column names into sentence case', () => {
    expect(sentenceCase('payableDebits')).toBe('Payable debits');
  });
});
