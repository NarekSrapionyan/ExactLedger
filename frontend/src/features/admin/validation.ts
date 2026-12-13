import { z } from 'zod';
import { GUID_PATTERN } from '@/lib/ids';
import { canonicalAmountError, isCurrency } from '@/lib/money';
import { percentToRateUnits } from '@/lib/format';

/** KnowledgeValidation.Code: 1–64 of A–Z, 0–9, '.', '_' or '-'. */
export const codeSchema = z
  .string()
  .trim()
  .min(1, 'Enter a code.')
  .max(64, 'Codes are at most 64 characters.')
  .regex(/^[A-Z0-9._-]+$/, 'Use uppercase letters, digits, “.”, “_” or “-”.');

export const guidSchema = z.string().trim().regex(GUID_PATTERN, 'Enter a valid ID (GUID).');

export const percentSchema = z
  .string()
  .trim()
  .refine((value) => percentToRateUnits(value) !== null, 'Enter a percentage from 0 to 100 with at most 6 decimals.');

export const noteSchema = (max: number, message: string) => z.string().trim().min(1, message).max(max, `At most ${max} characters.`);

/** "YYYY-MM-DDTHH:mm" from a datetime-local input, interpreted as UTC. */
export const utcInstantSchema = z.string().regex(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/, 'Enter a date and time.');

export function toUtcIso(local: string): string {
  return `${local}:00Z`;
}

/** An ISO timestamp from the API as a datetime-local value in UTC ("2026-01-01T00:00"). */
export function toUtcLocal(iso: string): string {
  const parsed = new Date(iso);
  return Number.isNaN(parsed.getTime()) ? '' : parsed.toISOString().slice(0, 16);
}

/**
 * Adds an issue for every amount field that is not a canonical amount in the form's currency.
 * `paths` are field names relative to the object being refined.
 */
export function checkAmounts(
  context: z.RefinementCtx,
  currency: string,
  fields: Array<{ path: Array<string | number>; value: string; optional?: boolean; allowZero?: boolean }>,
): void {
  if (!isCurrency(currency)) return;
  for (const field of fields) {
    if (field.optional && field.value.trim() === '') continue;
    const error = canonicalAmountError(field.value.trim(), currency, { allowZero: field.allowZero ?? true });
    if (error) context.addIssue({ code: 'custom', path: field.path, message: error });
  }
}

export const ROUNDING_MODES = [
  { value: 'HalfEven', label: 'Half-even (banker’s rounding)' },
  { value: 'HalfAwayFromZero', label: 'Half away from zero' },
  { value: 'TowardZero', label: 'Toward zero' },
] as const;
