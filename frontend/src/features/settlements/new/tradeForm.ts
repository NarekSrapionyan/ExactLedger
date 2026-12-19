import { z } from 'zod';
import type { TradeRequest } from '@/api/generated/model';
import { codeSchema, guidSchema, percentSchema, toUtcIso, utcInstantSchema } from '@/features/admin/validation';
import { percentToRateUnits } from '@/lib/format';
import { canonicalAmountError, CURRENCIES, isCurrency } from '@/lib/money';

const beneficiarySchema = z.object({
  lineId: z.string().trim().min(1, 'Enter a line ID.').max(64, 'Line IDs are at most 64 characters.'),
  partyId: guidSchema,
  kind: z.enum(['Remainder', 'Affiliate', 'Weight']),
  weight: z.string(),
  ratePercent: z.string(),
});

/** Mirrors SettlementCalculation validation (trade ≤ 100 chars, line ≤ 64, one pool shape). */
export const tradeSchema = z
  .object({
    tradeId: z.string().trim().min(1, 'Enter the marketplace trade ID.').max(100, 'Trade IDs are at most 100 characters.'),
    occurredAt: utcInstantSchema,
    currency: z.enum(CURRENCIES, 'Choose USD, JPY or KWD.'),
    gross: z.string(),
    regionCode: codeSchema,
    profileId: guidSchema,
    corporateCode: codeSchema,
    beneficiaries: z.array(beneficiarySchema).min(1, 'Add at least one beneficiary.'),
  })
  .superRefine((value, context) => {
    if (isCurrency(value.currency)) {
      const error = canonicalAmountError(value.gross.trim(), value.currency);
      if (error) context.addIssue({ code: 'custom', path: ['gross'], message: error });
    }
    const pool = value.beneficiaries.filter((line) => line.kind !== 'Affiliate');
    const remainders = pool.filter((line) => line.kind === 'Remainder').length;
    if (pool.length === 0) {
      context.addIssue({ code: 'custom', path: ['beneficiaries'], message: 'Add a remainder beneficiary or weighted pool shares for what is left after fees and affiliates.' });
    } else if (remainders > 0 && pool.length > 1) {
      context.addIssue({ code: 'custom', path: ['beneficiaries'], message: 'Use either one remainder beneficiary or weighted shares, not both.' });
    }
    const seen = new Set<string>();
    value.beneficiaries.forEach((line, index) => {
      if (seen.has(line.lineId.trim())) context.addIssue({ code: 'custom', path: ['beneficiaries', index, 'lineId'], message: 'Line IDs must be unique.' });
      seen.add(line.lineId.trim());
      if (line.kind === 'Weight' && !/^[1-9]\d{0,8}$/.test(line.weight.trim())) {
        context.addIssue({ code: 'custom', path: ['beneficiaries', index, 'weight'], message: 'Enter a whole weight of 1 or more.' });
      }
      if (line.kind === 'Affiliate' && !percentSchema.safeParse(line.ratePercent).success) {
        context.addIssue({ code: 'custom', path: ['beneficiaries', index, 'ratePercent'], message: 'Enter a percentage of the gross (0–100).' });
      }
    });
  });

export type TradeForm = z.infer<typeof tradeSchema>;

/** The fee profile and region of a client's last posted trade, offered again for the next one. */
export type TradeTerms = Pick<TradeForm, 'currency' | 'profileId' | 'corporateCode' | 'regionCode'>;

const TERMS_KEY = 'exactledger-last-trade-terms';

export function loadTradeTerms(clientId: string): TradeTerms | null {
  try {
    const raw = localStorage.getItem(`${TERMS_KEY}:${clientId}`);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as Partial<TradeTerms>;
    const { currency, profileId, corporateCode, regionCode } = parsed;
    return currency && isCurrency(currency) && profileId && corporateCode && regionCode ? { currency, profileId, corporateCode, regionCode } : null;
  } catch {
    return null;
  }
}

export function saveTradeTerms(clientId: string, form: TradeForm): void {
  const terms: TradeTerms = { currency: form.currency, profileId: form.profileId.trim(), corporateCode: form.corporateCode.trim(), regionCode: form.regionCode.trim() };
  try {
    localStorage.setItem(`${TERMS_KEY}:${clientId}`, JSON.stringify(terms));
  } catch {
    // Storage unavailable: the form simply starts empty next time.
  }
}

/** A readable, practically unique trade ID: "T-20261207-142530-7F3A". */
export function generateTradeId(now: Date = new Date()): string {
  const stamp = now.toISOString().replace(/[-:]/g, '').replace('T', '-').slice(0, 15);
  const suffix = crypto.getRandomValues(new Uint16Array(1))[0]?.toString(16).toUpperCase().padStart(4, '0') ?? '0000';
  return `T-${stamp}-${suffix}`;
}

export function newTradeForm(terms: TradeTerms | null = null): TradeForm {
  return {
    tradeId: '',
    occurredAt: new Date().toISOString().slice(0, 16),
    currency: terms?.currency ?? 'USD',
    gross: '',
    regionCode: terms?.regionCode ?? '',
    profileId: terms?.profileId ?? '',
    corporateCode: terms?.corporateCode ?? '',
    beneficiaries: [{ lineId: 'seller', partyId: '', kind: 'Remainder', weight: '', ratePercent: '' }],
  };
}

export function toTradeRequest(form: TradeForm): TradeRequest {
  return {
    tradeId: form.tradeId.trim(),
    occurredAt: toUtcIso(form.occurredAt),
    currency: form.currency,
    gross: { amount: form.gross.trim(), currency: form.currency },
    regionCode: form.regionCode.trim(),
    profileId: form.profileId.trim(),
    corporateCode: form.corporateCode.trim(),
    beneficiaries: form.beneficiaries.map((line) => ({
      lineId: line.lineId.trim(),
      partyId: line.partyId.trim(),
      kind: line.kind,
      weight: line.kind === 'Weight' ? Number(line.weight) : 0,
      rateUnits: line.kind === 'Affiliate' ? (percentToRateUnits(line.ratePercent) ?? 0) : 0,
    })),
  };
}
