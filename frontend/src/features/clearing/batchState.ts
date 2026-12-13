import type { BadgeTone } from '@/components/ui/Badge';

/** A readable batch label: "#CB-549" from the cut sequence (the API has no separate batch number). */
export function batchLabel(batch: { cutSequence: number | string }): string {
  return `#CB-${String(batch.cutSequence)}`;
}

export const BATCH_STATE: Readonly<Record<string, { label: string; tone: BadgeTone }>> = {
  Prepared: { label: 'Prepared', tone: 'primary' },
  Exported: { label: 'Exported', tone: 'warning' },
  Confirmed: { label: 'Confirmed', tone: 'success' },
};

export function batchStateOf(state: string): { label: string; tone: BadgeTone } {
  return BATCH_STATE[state] ?? { label: state, tone: 'neutral' };
}
