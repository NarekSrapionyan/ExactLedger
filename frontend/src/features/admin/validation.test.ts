import { describe, expect, it } from 'vitest';
import { toUtcIso, toUtcLocal, utcInstantSchema } from './validation';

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

  it('returns an empty value for text that is not an API timestamp', () => {
    expect(toUtcLocal('not a date')).toBe('');
  });
});
