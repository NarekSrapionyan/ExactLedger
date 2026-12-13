import { shortId } from '@/lib/format';

/** The reference shown for a settlement: the integrator's trade ID, else a short settlement ID. */
export function settlementReference(item: { id: string; tradeId?: string | null | undefined }): string {
  return item.tradeId ?? `STL-${shortId(item.id).toUpperCase()}`;
}
