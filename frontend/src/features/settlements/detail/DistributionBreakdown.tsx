import type { FullSettlementResponse, SettlementTraceResponse } from '@/api/generated/model';
import { isShareStep, lineSteps } from '@/api/settlement';
import { Card } from '@/components/ui/Card';
import { Money } from '@/components/ui/Money';
import { formatRateUnits, sentenceCase } from '@/lib/format';
import { isZeroAmount } from '@/lib/money';
import { PartyName } from './PartyName';

function Row({ label, value, strong = false, deduction = false }: { label: string; value: { amount: string; currency: string }; strong?: boolean; deduction?: boolean }) {
  return (
    <div className="flex items-baseline justify-between gap-4 border-b border-outline-variant py-3 last:border-0">
      <span className="text-body-lg text-on-surface-variant">{label}</span>
      <Money value={value} size={strong ? 'title-md' : 'body'} prefix={deduction && !isZeroAmount(value.amount) ? '– ' : ''} />
    </div>
  );
}

function regionalLabel(step: SettlementTraceResponse): string {
  return step.step === 'regional.none' ? 'Regional deductions' : `Regional: ${sentenceCase(step.step.replace('regional.', ''))}`;
}

/**
 * How the gross was split (design 04). Every amount is a trace result the backend calculated:
 * deductions on the left; beneficiary allocations on the right, with escrow and payable nested
 * under the share they are part of (never added on top).
 */
export function DistributionBreakdown({ settlement }: { settlement: FullSettlementResponse }) {
  const { trace, input, snapshot } = settlement;
  const regional = trace.filter((step) => step.step.startsWith('regional.'));
  const processor = trace.find((step) => step.step === 'processor.final');
  const commission = trace.find((step) => step.step === 'commission');
  const holdDays = String(snapshot.profile.content.holdDays);

  return (
    <Card className="p-5 sm:p-6">
      <h2 className="font-title text-title-lg text-on-surface">Distribution breakdown</h2>
      <p className="mt-1 text-body-md text-on-surface-variant">How the gross trade amount was split. Allocations nested under a parent are part of it, not additional.</p>
      <div className="mt-5 grid gap-8 lg:grid-cols-2">
        <div>
          <p className="font-label text-label-md text-on-surface-variant">Deductions</p>
          <div className="mt-1">
            <Row label="Gross trade amount" value={input.gross} strong />
            {regional.map((step) => <Row key={step.step} label={regionalLabel(step)} value={step.result} deduction />)}
            {processor && <Row label="Processing fee" value={processor.result} deduction />}
            {commission && <Row label="Platform commission" value={commission.result} deduction />}
          </div>
        </div>
        <div>
          <p className="font-label text-label-md text-on-surface-variant">Beneficiary allocations</p>
          <div className="mt-3 flex flex-col gap-3">
            {input.beneficiaries.map((line) => {
              const steps = lineSteps(trace, line.lineId);
              const share = steps.find((step) => isShareStep(step.step));
              const escrow = steps.find((step) => step.step === 'escrow');
              const payable = steps.find((step) => step.step === 'payable');
              if (!share) return null;
              if (line.kind === 'Affiliate') {
                return (
                  <div key={line.lineId} className="flex items-baseline justify-between gap-4 px-1 py-1">
                    <span className="text-body-md text-on-surface">Affiliate allocation (<PartyName partyId={line.partyId} />)</span>
                    <Money value={share.result} size="body" />
                  </div>
                );
              }
              return (
                <div key={line.lineId} className="rounded-md border border-outline-variant p-4">
                  <div className="flex items-baseline justify-between gap-4">
                    <span className="font-label text-title-md text-on-surface">
                      {line.kind === 'Remainder' ? 'Seller allocation' : `Pool share (weight ${String(line.weight)})`}
                      <span className="block text-body-md font-normal text-on-surface-variant"><PartyName partyId={line.partyId} /></span>
                    </span>
                    <Money value={share.result} size="title-lg" />
                  </div>
                  <div className="mt-3 space-y-2 border-l-2 border-outline-variant pl-4 text-body-md">
                    {escrow && !isZeroAmount(escrow.result.amount) && (
                      <div className="flex justify-between gap-4 text-on-surface-variant">
                        <span>Held in escrow ({escrow.rateUnits !== null && escrow.rateUnits !== undefined ? formatRateUnits(escrow.rateUnits) : ''} · {holdDays}-day hold)</span>
                        <Money value={escrow.result} size="body" tone="muted" />
                      </div>
                    )}
                    {payable && (
                      <div className="flex justify-between gap-4 text-on-surface-variant">
                        <span>Payable to seller</span>
                        <Money value={payable.result} size="body" />
                      </div>
                    )}
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      </div>
    </Card>
  );
}
