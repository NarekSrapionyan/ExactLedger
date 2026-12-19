/**
 * Display helpers for money. The backend is the only place money is calculated (PRP C-07):
 * amounts arrive as canonical decimal strings in the currency's exact precision
 * ("250.00" USD, "42800" JPY, "124.500" KWD) and are only re-grouped for display here,
 * never converted to a JavaScript number.
 */

export const CURRENCIES = ['USD', 'JPY', 'KWD'] as const;
export type Currency = (typeof CURRENCIES)[number];

/** Minor-unit digits per currency (backend currency reference data, version 1). */
export const CURRENCY_EXPONENT: Readonly<Record<Currency, number>> = { USD: 2, JPY: 0, KWD: 3 };

export interface MoneyValue {
  amount: string;
  currency: string;
}

const DECIMAL = /^(-?)(\d+)(?:\.(\d+))?$/;

export function isCurrency(value: string): value is Currency {
  return (CURRENCIES as readonly string[]).includes(value);
}

function group(digits: string): string {
  return digits.replace(/\B(?=(\d{3})+(?!\d))/g, ',');
}

/** "1234.50" → "1,234.50". Unrecognised input is returned unchanged rather than guessed. */
export function formatAmount(amount: string): string {
  const match = DECIMAL.exec(amount.trim());
  if (!match) {
    return amount;
  }
  const [, sign = '', integer = '', fraction] = match;
  return `${sign === '-' ? '−' : ''}${group(integer)}${fraction === undefined ? '' : `.${fraction}`}`;
}

/** `CUR amount`, e.g. "USD 1,234.50" or "JPY 42,800". The one formatter for every amount. */
export function formatMoney(amount: string, currency: string): string {
  return `${currency} ${formatAmount(amount)}`;
}

export function formatMoneyValue(value: MoneyValue): string {
  return formatMoney(value.amount, value.currency);
}

/** A deduction shown as "– USD 7.55" (the amount itself stays positive, as the API sends it). */
export function formatDeduction(value: MoneyValue): string {
  return `– ${formatMoneyValue(value)}`;
}

/** True when the decimal string is exactly zero ("0", "0.00", "-0.000"). */
export function isZeroAmount(amount: string): boolean {
  return /^-?0+(?:\.0+)?$/.test(amount.trim());
}

/** True when the decimal string is negative and non-zero. */
export function isNegativeAmount(amount: string): boolean {
  return amount.trim().startsWith('-') && !isZeroAmount(amount);
}

/**
 * Validates user input as a canonical positive amount for the currency, matching the backend's
 * MoneyText rules: digits only, no grouping, no leading zeros, exactly the currency's decimals.
 */
export function canonicalAmountError(input: string, currency: Currency, options: { allowZero?: boolean } = {}): string | null {
  const exponent = CURRENCY_EXPONENT[currency];
  const pattern = exponent === 0 ? /^(0|[1-9]\d*)$/ : new RegExp(`^(0|[1-9]\\d*)\\.\\d{${exponent}}$`);
  if (!pattern.test(input)) {
    return exponent === 0
      ? `Enter a whole ${currency} amount without decimals, e.g. 1000.`
      : `Enter the amount with exactly ${exponent} decimal places, e.g. ${exponent === 2 ? '250.00' : '1.250'}.`;
  }
  if (!options.allowZero && isZeroAmount(input)) {
    return 'The amount must be greater than zero.';
  }
  const digits = input.replace('.', '');
  if (digits.replace(/^0+/, '').length > 11 || BigInt(digits) > 99_999_999_999n) {
    return 'The amount is larger than the supported maximum.';
  }
  return null;
}

/** An example amount in the currency's precision, for placeholders. */
export function exampleAmount(currency: Currency): string {
  return { USD: '250.00', JPY: '42800', KWD: '124.500' }[currency];
}
