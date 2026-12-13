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

/**
 * A datetime-local value, interpreted as UTC: "YYYY-MM-DDTHH:mm", optionally with seconds and up
 * to three decimals (what the browser input supports). Seconds matter: the backend publishes a new
 * version only when it starts exactly where the previous one ends, and the mobile app sets seconds.
 */
export const utcInstantSchema = z.string().regex(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(?::\d{2}(?:\.\d{1,3})?)?$/, 'Enter a date and time.');

export function toUtcIso(local: string): string {
  return local.length === 16 ? `${local}:00Z` : `${local}Z`;
}

const API_INSTANT = /^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2})(?:\.(\d+))?(Z|[+-]\d{2}:\d{2})$/;

/**
 * An ISO timestamp from the API as a datetime-local value in UTC, keeping every second and
 * fraction ("2026-01-01T00:00", "2026-01-01T09:30:15", "2026-01-01T09:30:15.25"). The fraction is
 * copied as text, never rounded through a number.
 */
export function toUtcLocal(iso: string): string {
  const match = API_INSTANT.exec(iso);
  if (!match) {
    return '';
  }
  const [, wholeSeconds = '', fraction = '', offset = 'Z'] = match;
  const parsed = Date.parse(`${wholeSeconds}${offset}`);
  if (Number.isNaN(parsed)) {
    return '';
  }
  const utc = new Date(parsed).toISOString().slice(0, 19);
  const digits = fraction.replace(/0+$/, '');
  if (digits) {
    return `${utc}.${digits}`;
  }
  return utc.endsWith(':00') ? utc.slice(0, 16) : utc;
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
