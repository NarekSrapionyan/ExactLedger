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
 * to three decimals (the most a browser date-time control holds).
 */
export const utcInstantSchema = z.string().regex(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(?::\d{2}(?:\.\d{1,3})?)?$/, 'Enter a date and time.');

export function toUtcIso(local: string): string {
  return local.length === 16 ? `${local}:00Z` : `${local}Z`;
}

const API_INSTANT = /^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2})(?:\.(\d+))?(Z|[+-]\d{2}:\d{2})$/;

/** An ISO timestamp as UTC whole seconds and its fraction digits (copied as text), or null. */
function utcParts(iso: string): { seconds: string; fraction: string } | null {
  const match = API_INSTANT.exec(iso);
  if (!match) {
    return null;
  }
  const [, wholeSeconds = '', fraction = '', offset = 'Z'] = match;
  const parsed = Date.parse(`${wholeSeconds}${offset}`);
  return Number.isNaN(parsed) ? null : { seconds: new Date(parsed).toISOString().slice(0, 19), fraction };
}

/**
 * An ISO timestamp from the API as a datetime-local value in UTC ("2026-01-01T00:00",
 * "2026-01-01T09:30:15", "2026-01-01T09:30:15.123"). Seconds are kept; a fraction is cut to the
 * milliseconds the control can show. The exact server value is kept separately (see sendBoundary).
 */
export function toUtcLocal(iso: string): string {
  const parts = utcParts(iso);
  if (!parts) {
    return '';
  }
  const digits = parts.fraction.slice(0, 3).replace(/0+$/, '');
  if (digits) {
    return `${parts.seconds}.${digits}`;
  }
  return parts.seconds.endsWith(':00') ? parts.seconds.slice(0, 16) : parts.seconds;
}

/**
 * The boundary to send. The backend publishes a version only when it starts exactly where the
 * previous one ends, and PostgreSQL keeps microseconds, so while the field still shows the server's
 * boundary the exact server value is sent, whatever precision the browser control has. A boundary
 * the user changed is sent as entered.
 */
export function sendBoundary(local: string, exact: string): string {
  return exact !== '' && toUtcLocal(exact) === local ? exact : toUtcIso(local);
}

/** A key that sorts instants at the backend's full precision (100 ns), or null for invalid text. */
export function instantKey(iso: string): string | null {
  const parts = utcParts(iso);
  return parts ? `${parts.seconds}.${parts.fraction.padEnd(7, '0')}` : null;
}

/** The form fields of an effective period: what each control shows and the exact server value. */
export interface PeriodFields {
  effectiveFrom: string;
  effectiveFromExact: string;
  effectiveTo: string;
  effectiveToExact: string;
}

export const periodSchemaFields = {
  effectiveFrom: utcInstantSchema,
  effectiveFromExact: z.string(),
  effectiveTo: utcInstantSchema,
  effectiveToExact: z.string(),
};

export const EMPTY_PERIOD: PeriodFields = { effectiveFrom: '', effectiveFromExact: '', effectiveTo: '', effectiveToExact: '' };

/** The period of saved content, or for a new version one that starts exactly where it ended. */
export function periodFieldsFrom(content: { effectiveFrom: string; effectiveTo: string }, asNewVersion: boolean): PeriodFields {
  const from = asNewVersion ? content.effectiveTo : content.effectiveFrom;
  const to = asNewVersion ? '' : content.effectiveTo;
  return { effectiveFrom: toUtcLocal(from), effectiveFromExact: from, effectiveTo: to ? toUtcLocal(to) : '', effectiveToExact: to };
}

export function periodRequest(period: PeriodFields): { effectiveFrom: string; effectiveTo: string } {
  return { effectiveFrom: sendBoundary(period.effectiveFrom, period.effectiveFromExact), effectiveTo: sendBoundary(period.effectiveTo, period.effectiveToExact) };
}

/** Adds an issue when the end is not after the start, comparing the boundaries that will be sent. */
export function checkPeriod(context: z.RefinementCtx, period: PeriodFields): void {
  const { effectiveFrom, effectiveTo } = periodRequest(period);
  const from = instantKey(effectiveFrom);
  const to = instantKey(effectiveTo);
  if (from !== null && to !== null && from >= to) {
    context.addIssue({ code: 'custom', path: ['effectiveTo'], message: 'The end must be after the start.' });
  }
}

/** A hint under a date field whose server value is finer than the control can show. */
export function exactBoundaryHint(local: string, exact: string): string | undefined {
  const parts = utcParts(exact);
  if (!parts || parts.fraction.replace(/0+$/, '').length <= 3 || toUtcLocal(exact) !== local) {
    return undefined;
  }
  return `Kept exactly as ${parts.seconds.replace('T', ' ')}.${parts.fraction.replace(/0+$/, '')} UTC unless you change it.`;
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
