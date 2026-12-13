import type { SettlementTraceResponse } from '@/api/generated/model';
import { formatRateUnits } from '@/lib/format';

const LABELS: Readonly<Record<string, { label: string; explanation: string }>> = {
  'regional.none': { label: 'Regional deduction', explanation: 'The region has no published deduction, so nothing is deducted.' },
  'processor.percentage': { label: 'Processor fee, percentage part', explanation: 'The processor rate applied to the gross amount.' },
  'processor.final': { label: 'Processor fee', explanation: 'Percentage plus the fixed fee, limited by the profile’s floor and cap.' },
  commission: { label: 'Platform commission', explanation: 'The commission rate applied to the gross amount.' },
  affiliate: { label: 'Affiliate share', explanation: 'The affiliate’s rate applied to the gross amount.' },
  'pool.weight': { label: 'Seller pool, weighted share', explanation: 'What is left after fees and affiliates, split by weight with the largest-remainder method.' },
  'pool.remainder': { label: 'Seller pool, remainder', explanation: 'The single remainder beneficiary receives everything left after fees and affiliates.' },
  escrow: { label: 'Escrow hold', explanation: 'The profile’s escrow rate applied to the beneficiary’s share; held until the hold period ends.' },
  payable: { label: 'Payable now', explanation: 'The beneficiary’s share minus the escrow hold, credited to their payable account.' },
};

const ROUNDING: Readonly<Record<string, string>> = {
  HalfEven: 'Half-even',
  HalfAwayFromZero: 'Half away from zero',
  TowardZero: 'Toward zero',
};

/** "Processor fee", "Regional deduction (DEMO-LEVY)" … for a backend trace step name. */
export function stepLabel(step: string): string {
  if (step.startsWith('regional.') && step !== 'regional.none') {
    return `Regional deduction (${step.slice('regional.'.length)})`;
  }
  return LABELS[step]?.label ?? step;
}

export function stepExplanation(step: string): string {
  if (step.startsWith('regional.') && step !== 'regional.none') {
    return 'The published regional rate applied to the gross amount, in rule sequence order.';
  }
  return LABELS[step]?.explanation ?? '';
}

export function roundingLabel(mode: string | null): string {
  return mode ? (ROUNDING[mode] ?? mode) : '';
}

/** The inputs of one step as short text: rate, fraction, quotient and remainder, tie-break order. */
export function stepInputs(step: SettlementTraceResponse): string[] {
  const parts: string[] = [];
  if (step.rateUnits !== null && step.rateUnits !== undefined) parts.push(`Rate ${formatRateUnits(step.rateUnits)}`);
  if (step.weight !== null && step.weight !== undefined) parts.push(`Weight ${String(step.weight)}`);
  if (step.numerator && step.denominator) parts.push(`Fraction ${step.numerator} / ${step.denominator}`);
  if (step.quotient) parts.push(`Quotient ${step.quotient}${step.remainder ? `, remainder ${step.remainder}` : ''}`);
  if (step.tieBreakOrder && step.tieBreakOrder.length > 0) parts.push(`Tie-break order ${step.tieBreakOrder.join(', ')}`);
  return parts;
}
