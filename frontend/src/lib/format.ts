/** Formatting for timestamps, identifiers and rates. All times are shown in UTC. */

const dateTime = new Intl.DateTimeFormat('en-US', {
  timeZone: 'UTC', month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
});
const fullDateTime = new Intl.DateTimeFormat('en-US', {
  timeZone: 'UTC', month: 'short', day: 'numeric', year: 'numeric', hour: '2-digit', minute: '2-digit', second: '2-digit', hourCycle: 'h23',
});
const date = new Intl.DateTimeFormat('en-US', { timeZone: 'UTC', month: 'short', day: 'numeric', year: 'numeric' });

function parse(value: string): Date | null {
  const parsed = new Date(value);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
}

/** "Nov 29, 07:42 UTC" */
export function formatDateTime(value: string): string {
  const parsed = parse(value);
  return parsed ? `${dateTime.format(parsed)} UTC` : value;
}

/** "Nov 29, 2026 · 07:42:18 UTC" */
export function formatFullDateTime(value: string): string {
  const parsed = parse(value);
  if (!parsed) {
    return value;
  }
  const parts = fullDateTime.formatToParts(parsed);
  const pick = (type: Intl.DateTimeFormatPartTypes) => parts.find((part) => part.type === type)?.value ?? '';
  return `${pick('month')} ${pick('day')}, ${pick('year')} · ${pick('hour')}:${pick('minute')}:${pick('second')} UTC`;
}

/** "Nov 29, 2026" for ISO timestamps or plain dates ("2026-11-29"). */
export function formatDate(value: string): string {
  const parsed = parse(/^\d{4}-\d{2}-\d{2}$/.test(value) ? `${value}T00:00:00Z` : value);
  return parsed ? date.format(parsed) : value;
}

/** "in 3 days", "2 hours ago", "in 5 minutes": a rough distance from now for due dates and expiries. */
export function formatRelative(value: string, now: number = Date.now()): string {
  const target = Date.parse(value);
  if (Number.isNaN(target)) {
    return value;
  }
  const difference = target - now;
  const minutes = Math.round(Math.abs(difference) / 60_000);
  const [count, unit] =
    minutes < 60 ? [minutes, 'minute'] : minutes < 48 * 60 ? [Math.round(minutes / 60), 'hour'] : [Math.round(minutes / 1440), 'day'];
  if (count === 0) {
    return 'just now';
  }
  const text = `${count} ${unit}${count === 1 ? '' : 's'}`;
  return difference >= 0 ? `in ${text}` : `${text} ago`;
}

/** Today's date in UTC as YYYY-MM-DD. */
export function todayUtc(now: Date = new Date()): string {
  return now.toISOString().slice(0, 10);
}

/** First day of the current UTC month as YYYY-MM-DD. */
export function monthStartUtc(now: Date = new Date()): string {
  return `${now.toISOString().slice(0, 7)}-01`;
}

/** First 8 characters of an identifier, for compact display ("7ea2f057"). */
export function shortId(id: string): string {
  return id.replace(/-/g, '').slice(0, 8);
}

/**
 * Rate units (percent × 1,000,000) as a percentage with at least two decimals:
 * 2900000 → "2.90%", 12000000 → "12.00%", 2500 → "0.0025%". Integer arithmetic only.
 */
export function formatRateUnits(rateUnits: number | string): string {
  const text = String(rateUnits).trim();
  if (!/^\d+$/.test(text)) {
    return text;
  }
  const units = BigInt(text);
  const integer = units / 1_000_000n;
  let fraction = (units % 1_000_000n).toString().padStart(6, '0').replace(/0+$/, '');
  if (fraction.length < 2) {
    fraction = fraction.padEnd(2, '0');
  }
  return `${integer.toString()}.${fraction}%`;
}

/**
 * A percentage typed by a user ("2.9", "12", "0.0025") as rate units, or null when invalid.
 * Mirrors the backend's PercentageText rules: 0–100 with at most six decimal places.
 */
export function percentToRateUnits(input: string): number | null {
  const match = /^(0|[1-9]\d{0,2})(?:\.(\d{1,6}))?$/.exec(input.trim());
  if (!match) {
    return null;
  }
  const units = BigInt(match[1] ?? '0') * 1_000_000n + BigInt((match[2] ?? '').padEnd(6, '0') || '0');
  return units > 100_000_000n ? null : Number(units);
}

/** Rate units as an editable percentage string: 2900000 → "2.9". */
export function rateUnitsToPercent(rateUnits: number | string): string {
  return formatRateUnits(rateUnits).replace('%', '').replace(/\.?0+$/, '') || '0';
}

/** "1 record", "3 records"; pass the plural for irregular words. */
export function plural(count: number | string, singular: string, pluralForm = `${singular}s`): string {
  return `${String(count)} ${String(count) === '1' ? singular : pluralForm}`;
}

/** camelCase or PascalCase → "Sentence case" ("payableDebits" → "Payable debits"). */
export function sentenceCase(value: string): string {
  const spaced = value.replace(/([a-z0-9])([A-Z])/g, '$1 $2').replace(/[-_.]+/g, ' ').toLowerCase();
  return spaced.charAt(0).toUpperCase() + spaced.slice(1);
}

/** Initials for an avatar: "payee-seller-1" → "PS", "finance" → "FI". */
export function initials(name: string): string {
  const words = name.split(/[\s._-]+/).filter((word) => /[a-z]/i.test(word));
  const letters = words.length > 1 ? `${words[0]?.[0] ?? ''}${words[1]?.[0] ?? ''}` : (words[0] ?? name).slice(0, 2);
  return letters.toUpperCase();
}
