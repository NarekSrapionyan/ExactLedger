import type { ReportResponse } from '@/api/generated/model';
import { CURRENCY_EXPONENT, isCurrency, type MoneyValue } from '@/lib/money';

/** Zero written in the currency's precision ("0.00", "0", "0.000"). A formatting constant, not a calculation. */
export function zeroAmount(currency: string): string {
  const exponent = isCurrency(currency) ? CURRENCY_EXPONENT[currency] : 2;
  return exponent === 0 ? '0' : `0.${'0'.repeat(exponent)}`;
}

/**
 * A total the backend computed over the whole filtered report, e.g. "reserved" for USD.
 * When the report has no rows for the currency the total is zero.
 */
export function reportTotal(report: ReportResponse | undefined, currency: string, column: string): MoneyValue | null {
  if (!report) {
    return null;
  }
  const amount = report.totals.find((total) => total.currency === currency)?.amounts[column];
  return { amount: amount ?? zeroAmount(currency), currency };
}

/** Columns whose cells are amounts in the row's currency. */
export const MONEY_COLUMNS = new Set([
  'debit', 'credit', 'balance', 'reserved', 'available', 'difference', 'amount', 'paid', 'instructions',
  'payableDebits', 'bankCredits', 'grossAllocation', 'deductions', 'heldEscrow', 'releasedEscrow', 'confirmedPayouts',
]);

/** Columns holding identifiers (shown shortened, monospaced, full value on hover). */
export const ID_COLUMNS = new Set(['accountId', 'partyId', 'journalEntryId', 'batchId', 'instructionId', 'id', 'reversalOf']);

/** Columns holding UTC timestamps or dates. */
export const TIME_COLUMNS = new Set(['postedAtUtc', 'businessDate']);
