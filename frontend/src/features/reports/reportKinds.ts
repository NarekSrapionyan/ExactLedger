import type { ReportKind } from '@/lib/roles';

export interface ReportKindInfo {
  label: string;
  description: string;
  /** Filters the backend accepts for the kind (reports.md). */
  period: boolean;
  batch: boolean;
  party: 'none' | 'optional' | 'required';
}

export const REPORT_KINDS: Readonly<Record<ReportKind, ReportKindInfo>> = {
  'trial-balance': { label: 'Trial balance', description: 'Debits, credits and difference per currency, for all time or a UTC period of posting dates.', period: true, batch: false, party: 'none' },
  'account-balances': { label: 'Account balances', description: 'Current finalized balances, reservations and available payables per account.', period: false, batch: false, party: 'optional' },
  'journal-register': { label: 'Journal register', description: 'Finalized journal lines with immutable references and reversals.', period: true, batch: true, party: 'none' },
  'payee-statement': { label: 'Payee statements', description: 'One payee’s allocations, refund deductions, escrow movements, reservations and confirmed payouts.', period: true, batch: false, party: 'required' },
  'payout-instructions': { label: 'Payout instructions', description: 'Frozen instructions with their reserved and paid amounts.', period: true, batch: true, party: 'optional' },
  'batch-summary': { label: 'Batch summary', description: 'Per batch: instructions = reserved + paid; paid = payable debits = simulated bank credits.', period: true, batch: true, party: 'none' },
};

const LABELS: Readonly<Record<string, string>> = {
  accountId: 'Account',
  partyId: 'Party',
  accountType: 'Type',
  journalEntryId: 'Journal entry',
  lineNumber: 'Line',
  postedAtUtc: 'Posted',
  reversalOf: 'Reversal of',
  instructionId: 'Instruction',
  batchId: 'Batch',
  businessDate: 'Business date',
  instructionCount: 'Instructions',
  instructions: 'Instructed',
  isReconciled: 'Reconciled',
  heldEscrow: 'Held escrow',
  releasedEscrow: 'Released escrow',
  grossAllocation: 'Gross allocation',
  confirmedPayouts: 'Confirmed payouts',
  payableDebits: 'Payable debits',
  bankCredits: 'Bank credits',
  entryCount: 'Entries',
};

export function columnLabel(column: string): string {
  return LABELS[column] ?? column.charAt(0).toUpperCase() + column.slice(1).replace(/([a-z0-9])([A-Z])/g, '$1 $2').toLowerCase();
}
