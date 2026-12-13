import type { ReactNode } from 'react';
import type { MaterialSymbol } from 'material-symbols';
import { cn } from '@/lib/cn';
import { Icon } from './Icon';

export type BadgeTone = 'success' | 'warning' | 'error' | 'neutral' | 'primary';

const TONES: Record<BadgeTone, string> = {
  success: 'bg-success-container text-on-success-container',
  warning: 'bg-warning-container text-on-warning-container',
  error: 'bg-error-container text-on-error-container',
  neutral: 'bg-surface-container text-on-surface-variant',
  primary: 'bg-primary-container text-on-primary-container',
};

const DOTS: Record<BadgeTone, string> = {
  success: 'bg-success',
  warning: 'bg-warning',
  error: 'bg-error',
  neutral: 'bg-outline',
  primary: 'bg-primary',
};

/** A status label: a coloured dot (or icon) and text. Semantic colours always carry a text label. */
export function Badge({ tone = 'neutral', icon, children, className }: { tone?: BadgeTone; icon?: MaterialSymbol; children: ReactNode; className?: string }) {
  return (
    <span className={cn('inline-flex h-[22px] items-center gap-1.5 whitespace-nowrap rounded px-2 font-label text-label-md', TONES[tone], className)}>
      {icon ? <Icon name={icon} size={14} /> : <span aria-hidden="true" className={cn('h-1.5 w-1.5 shrink-0 rounded-full', DOTS[tone])} />}
      {children}
    </span>
  );
}
