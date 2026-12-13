import { describe, expect, it } from 'vitest';
import { canonicalAmountError, formatAmount, formatDeduction, formatMoney, isNegativeAmount, isZeroAmount } from './money';

describe('formatMoney', () => {
  it('keeps each currency’s exact precision and groups thousands', () => {
    expect(formatMoney('250.00', 'USD')).toBe('USD 250.00');
    expect(formatMoney('42800', 'JPY')).toBe('JPY 42,800');
    expect(formatMoney('124.500', 'KWD')).toBe('KWD 124.500');
    expect(formatMoney('48290.45', 'USD')).toBe('USD 48,290.45');
  });

  it('formats aggregates beyond the JavaScript safe integer range without losing digits', () => {
    expect(formatAmount('123456789012345678901.23')).toBe('123,456,789,012,345,678,901.23');
  });

  it('shows negative amounts with a minus sign', () => {
    expect(formatMoney('-184.45', 'USD')).toBe('USD −184.45');
  });

  it('returns unrecognised input unchanged instead of guessing', () => {
    expect(formatAmount('n/a')).toBe('n/a');
  });

  it('writes deductions with a leading dash', () => {
    expect(formatDeduction({ amount: '7.55', currency: 'USD' })).toBe('– USD 7.55');
  });
});

describe('amount predicates', () => {
  it('recognises zero in any precision', () => {
    expect(isZeroAmount('0.00')).toBe(true);
    expect(isZeroAmount('0')).toBe(true);
    expect(isZeroAmount('-0.000')).toBe(true);
    expect(isZeroAmount('0.01')).toBe(false);
  });

  it('recognises negative non-zero amounts', () => {
    expect(isNegativeAmount('-0.01')).toBe(true);
    expect(isNegativeAmount('-0.00')).toBe(false);
    expect(isNegativeAmount('5.00')).toBe(false);
  });
});

describe('canonicalAmountError', () => {
  it('accepts the canonical form of each currency', () => {
    expect(canonicalAmountError('250.00', 'USD')).toBeNull();
    expect(canonicalAmountError('1000', 'JPY')).toBeNull();
    expect(canonicalAmountError('1.234', 'KWD')).toBeNull();
  });

  it('rejects the wrong number of decimals, grouping and leading zeros (backend MoneyText rules)', () => {
    expect(canonicalAmountError('250', 'USD')).not.toBeNull();
    expect(canonicalAmountError('250.0', 'USD')).not.toBeNull();
    expect(canonicalAmountError('2.345', 'USD')).not.toBeNull();
    expect(canonicalAmountError('1000.0', 'JPY')).not.toBeNull();
    expect(canonicalAmountError('1,000.00', 'USD')).not.toBeNull();
    expect(canonicalAmountError('0250.00', 'USD')).not.toBeNull();
    expect(canonicalAmountError('-1.00', 'USD')).not.toBeNull();
  });

  it('rejects zero unless allowed, and amounts above the Money range', () => {
    expect(canonicalAmountError('0.00', 'USD')).toBe('The amount must be greater than zero.');
    expect(canonicalAmountError('0.00', 'USD', { allowZero: true })).toBeNull();
    expect(canonicalAmountError('999999999.99', 'USD')).toBeNull();
    expect(canonicalAmountError('1000000000.00', 'USD')).toBe('The amount is larger than the supported maximum.');
  });
});
