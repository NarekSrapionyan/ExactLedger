import type { ReactNode } from 'react';
import type { MaterialSymbol } from 'material-symbols';
import { cn } from '@/lib/cn';
import type { MoneyValue } from '@/lib/money';
import { Card } from './ui/Card';
import { Icon } from './ui/Icon';
import { Money } from './ui/Money';

interface KpiCardProps {
  label: string;
  value: MoneyValue | null;
  icon?: MaterialSymbol;
  badge?: ReactNode;
  note?: ReactNode;
  tone?: 'default' | 'warning' | 'success';
  /** The large "hero" card of an overview. */
  hero?: boolean;
  footer?: ReactNode;
  className?: string;
}

/** A KPI card with an exact, backend-provided amount (never computed in the browser). */
export function KpiCard({ label, value, icon, badge, note, tone = 'default', hero = false, footer, className }: KpiCardProps) {
  return (
    <Card className={cn('flex h-full flex-col', hero ? 'p-5 sm:p-6' : 'p-5', className)}>
      <div className="flex items-start justify-between gap-3">
        <p className="text-body-md text-on-surface-variant">{label}</p>
        {badge ?? (icon && <Icon name={icon} size={18} className="text-outline" />)}
      </div>
      <p className="mt-2">
        {value ? (
          <Money
            value={value}
            size={hero ? 'display-xl' : 'headline-md'}
            tone={tone}
            className={hero ? undefined : 'max-sm:whitespace-normal max-sm:text-title-lg'}
          />
        ) : (
          <span className="text-headline-md text-on-surface-variant">Not available</span>
        )}
      </p>
      {note && <div className="mt-2 text-body-md text-on-surface-variant">{note}</div>}
      {footer && <div className="mt-5 border-t border-outline-variant pt-4">{footer}</div>}
    </Card>
  );
}
