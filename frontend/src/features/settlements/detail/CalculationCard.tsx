import type { FullSettlementResponse, SettlementTraceResponse } from '@/api/generated/model';
import { Link } from 'react-router';
import { Card } from '@/components/ui/Card';
import { Icon } from '@/components/ui/Icon';
import { KeyValue } from '@/components/ui/Layout';
import { formatRateUnits, sentenceCase } from '@/lib/format';
import { formatMoneyValue } from '@/lib/money';

const ROUNDING: Readonly<Record<string, string>> = {
  HalfEven: 'rounded half-even',
  HalfAwayFromZero: 'rounded half away from zero',
  TowardZero: 'rounded toward zero',
};

function rate(step: SettlementTraceResponse): string {
  return step.rateUnits === null || step.rateUnits === undefined ? '' : formatRateUnits(step.rateUnits);
}

function rounding(step: SettlementTraceResponse): string {
  return step.roundingMode ? ` (${ROUNDING[step.roundingMode] ?? step.roundingMode})` : '';
}

/**
 * Calculation details (design 04): the rate, base and rounding of each step, read from the trace
 * the backend stored with the settlement. Nothing is recalculated here.
 */
export function CalculationCard({ settlement }: { settlement: FullSettlementResponse }) {
  const { trace, snapshot } = settlement;
  const profile = snapshot.profile.content;
  const percentage = trace.find((step) => step.step === 'processor.percentage');
  const processor = trace.find((step) => step.step === 'processor.final');
  const commission = trace.find((step) => step.step === 'commission');
  const affiliates = trace.filter((step) => step.step === 'affiliate');
  const escrows = trace.filter((step) => step.step === 'escrow');
  const regional = trace.filter((step) => step.step.startsWith('regional.') && step.step !== 'regional.none');
  const bounds = [
    profile.processorFloor ? `floor ${formatMoneyValue(profile.processorFloor)}` : null,
    profile.processorCap ? `cap ${formatMoneyValue(profile.processorCap)}` : null,
  ].filter(Boolean);

  return (
    <Card className="p-5">
      <div className="flex items-start justify-between gap-3">
        <h2 className="font-title text-title-lg text-on-surface">Calculation details</h2>
        <Link to={`/settlements/${settlement.id}/trace`} className="inline-flex shrink-0 items-center gap-1 font-label text-label-md text-primary hover:underline">
          Full trace <Icon name="arrow_forward" size={16} />
        </Link>
      </div>
      <dl className="mt-4 flex flex-col gap-4">
        {regional.map((step) => (
          <KeyValue key={step.step} label={`Regional: ${sentenceCase(step.step.replace('regional.', ''))}`}>
            {rate(step)} of gross{rounding(step)} = {formatMoneyValue(step.result)}
          </KeyValue>
        ))}
        {percentage && processor && (
          <KeyValue label="Processing fee">
            {rate(percentage)} = {formatMoneyValue(percentage.result)}, + {formatMoneyValue(profile.processorFixed)} fixed
            {bounds.length > 0 ? ` (${bounds.join(', ')})` : ''} = {formatMoneyValue(processor.result)}
          </KeyValue>
        )}
        {commission && (
          <KeyValue label="Platform commission">
            {rate(commission)} of gross{rounding(commission)} = {formatMoneyValue(commission.result)}
          </KeyValue>
        )}
        {affiliates.map((step) => (
          <KeyValue key={`${step.step}-${step.lineId ?? ''}`} label={`Affiliate rate (${step.lineId ?? ''})`}>
            {rate(step)} of gross{rounding(step)} = {formatMoneyValue(step.result)}
          </KeyValue>
        ))}
        {trace.filter((step) => step.step === 'pool.weight').map((step) => (
          <KeyValue key={`weight-${step.lineId ?? ''}`} label={`Pool share (${step.lineId ?? ''})`}>
            Weight {String(step.weight ?? '')}: {step.numerator} / {step.denominator} → {formatMoneyValue(step.result)} (largest remainder)
          </KeyValue>
        ))}
        {escrows.map((step) => (
          <KeyValue key={`escrow-${step.lineId ?? ''}`} label={`Escrow reserve (${step.lineId ?? ''})`}>
            {rate(step)} of {formatMoneyValue(step.base)}{rounding(step)} = {formatMoneyValue(step.result)}
          </KeyValue>
        ))}
      </dl>
    </Card>
  );
}
