import { cn } from '@/lib/cn';
import { formatMoney, type MoneyValue } from '@/lib/money';

type MoneySize = 'display-xl' | 'display-lg' | 'headline-md' | 'title-lg' | 'title-md' | 'body';
type MoneyTone = 'default' | 'success' | 'warning' | 'error' | 'muted';

const SIZES: Record<MoneySize, string> = {
  'display-xl': 'text-display-lg-mobile sm:text-display-lg xl:text-display-xl',
  'display-lg': 'text-display-lg-mobile sm:text-display-lg',
  'headline-md': 'text-headline-md',
  'title-lg': 'text-title-lg',
  'title-md': 'text-body-md font-medium',
  body: 'text-body-md',
};

const TONES: Record<MoneyTone, string> = {
  default: 'text-on-surface',
  success: 'text-success',
  warning: 'text-warning',
  error: 'text-error',
  muted: 'text-on-surface-variant',
};

interface MoneyProps {
  value: MoneyValue;
  size?: MoneySize;
  tone?: MoneyTone;
  /** Prefix shown before the currency, e.g. "– " for a deduction. */
  prefix?: string;
  className?: string;
}

/** An amount as `CUR 1,234.50` in tabular numerals. Display only; never calculated client-side. */
export function Money({ value, size = 'title-md', tone = 'default', prefix = '', className }: MoneyProps) {
  return (
    <span className={cn('tnum whitespace-nowrap', SIZES[size], TONES[tone], className)}>
      {prefix}
      {formatMoney(value.amount, value.currency)}
    </span>
  );
}
