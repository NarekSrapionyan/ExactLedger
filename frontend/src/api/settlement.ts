import type {
  FullSettlementResponse,
  PayeeSettlementResponse,
  SettlementTraceResponse,
} from './generated/model';

export type SettlementDetail = FullSettlementResponse | PayeeSettlementResponse;

/** Finance, Admin, Auditor and the owning Integrator receive the full settlement; a Payee only its own slice. */
export function isFullSettlement(settlement: SettlementDetail): settlement is FullSettlementResponse {
  return 'snapshot' in settlement && 'input' in settlement;
}

/** Trace steps of one beneficiary line, in calculation order. */
export function lineSteps(trace: readonly SettlementTraceResponse[], lineId: string): SettlementTraceResponse[] {
  return trace.filter((step) => step.lineId === lineId);
}

/** The first trace step with the given name (e.g. "processor.final"). */
export function findStep(trace: readonly SettlementTraceResponse[], step: string): SettlementTraceResponse | undefined {
  return trace.find((item) => item.step === step);
}

/** Steps that allocate a beneficiary's share before escrow: "pool.remainder", "pool.weight", "affiliate". */
export function isShareStep(step: string): boolean {
  return step.startsWith('pool.') || step === 'affiliate';
}
