import { describe, expect, it } from 'vitest';
import { exactBoundaryHint, instantKey, sendBoundary, toUtcIso, toUtcLocal, utcInstantSchema } from './validation';

describe('effective-period instants', () => {
  it('keeps seconds and fractions from the API exactly', () => {
    expect(toUtcLocal('2027-01-01T00:00:00+00:00')).toBe('2027-01-01T00:00');
    expect(toUtcLocal('2027-01-01T09:30:15Z')).toBe('2027-01-01T09:30:15');
    expect(toUtcLocal('2027-01-01T09:30:15.250+00:00')).toBe('2027-01-01T09:30:15.25');
  });

  it('converts an offset to UTC without losing seconds', () => {
    expect(toUtcLocal('2027-01-01T04:00:07+04:00')).toBe('2027-01-01T00:00:07');
  });

  it('sends what the input holds, adding seconds only when the input has none', () => {
    expect(toUtcIso('2027-01-01T00:00')).toBe('2027-01-01T00:00:00Z');
    expect(toUtcIso('2027-01-01T09:30:15')).toBe('2027-01-01T09:30:15Z');
    expect(toUtcIso('2027-01-01T09:30:15.25')).toBe('2027-01-01T09:30:15.25Z');
  });

  it('accepts minutes, seconds and milliseconds from the date-time input', () => {
    for (const value of ['2027-01-01T00:00', '2027-01-01T00:00:59', '2027-01-01T00:00:59.999']) {
      expect(utcInstantSchema.safeParse(value).success).toBe(true);
    }
    expect(utcInstantSchema.safeParse('2027-01-01').success).toBe(false);
  });

  it('shows a microsecond boundary to the millisecond, which the control and the schema accept', () => {
    const shown = toUtcLocal('2027-01-01T09:30:15.123456Z');

    expect(shown).toBe('2027-01-01T09:30:15.123');
    expect(utcInstantSchema.safeParse(shown).success).toBe(true);
  });

  it('sends the exact server boundary while the field still shows it', () => {
    const exact = '2027-01-01T09:30:15.123456Z';

    expect(sendBoundary(toUtcLocal(exact), exact)).toBe(exact);
    expect(sendBoundary('2027-01-01T09:30:16', exact)).toBe('2027-01-01T09:30:16Z');
    expect(sendBoundary('2027-01-01T09:30', '')).toBe('2027-01-01T09:30:00Z');
  });

  it('orders instants at full precision, whatever their offset', () => {
    expect(instantKey('2027-01-01T09:30:15.1234Z')! < instantKey('2027-01-01T09:30:15.123456Z')!).toBe(true);
    expect(instantKey('2027-01-01T13:30:15.5+04:00')).toBe(instantKey('2027-01-01T09:30:15.5000000Z'));
  });

  it('explains when a field keeps a boundary finer than it shows', () => {
    const exact = '2027-01-01T09:30:15.123456Z';

    expect(exactBoundaryHint('2027-01-01T09:30:15.123', exact)).toBe('Kept exactly as 2027-01-01 09:30:15.123456 UTC unless you change it.');
    expect(exactBoundaryHint('2027-01-01T10:00', exact)).toBeUndefined();
    expect(exactBoundaryHint('2027-01-01T09:30:15', '2027-01-01T09:30:15Z')).toBeUndefined();
  });

  it('returns an empty value for text that is not an API timestamp', () => {
    expect(toUtcLocal('not a date')).toBe('');
  });
});
