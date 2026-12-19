import type { ReactNode } from 'react';
import { Link } from 'react-router';
import type { MaterialSymbol } from 'material-symbols';
import { cn } from '@/lib/cn';
import { Icon } from './Icon';

export interface Crumb {
  label: ReactNode;
  to?: string;
  mono?: boolean;
}

/** "Settlements / STL-2026-88412" above the title of detail pages. */
export function Breadcrumbs({ items, className }: { items: readonly Crumb[]; className?: string }) {
  return (
    <nav aria-label="Breadcrumb" className={className}>
      <ol className="flex flex-wrap items-center gap-1.5 text-label-md">
        {items.map((item, index) => (
          <li key={index} className="flex min-w-0 items-center gap-1.5">
            {index > 0 && <span aria-hidden="true" className="text-outline">/</span>}
            {item.to ? (
              <Link to={item.to} className={cn('text-on-surface-variant transition-colors hover:text-on-surface', item.mono && 'font-mono text-mono-sm')}>
                {item.label}
              </Link>
            ) : (
              <span aria-current="page" className={cn('text-on-surface', item.mono && 'block max-w-[60vw] truncate font-mono text-mono-sm sm:max-w-none')}>
                {item.label}
              </span>
            )}
          </li>
        ))}
      </ol>
    </nav>
  );
}

/** Label/value pairs as a description list. */
export function KeyValue({ label, children, className }: { label: ReactNode; children: ReactNode; className?: string }) {
  return (
    <div className={className}>
      <dt className="text-body-sm text-on-surface-variant">{label}</dt>
      <dd className="mt-1 break-words text-body-md text-on-surface">{children}</dd>
    </div>
  );
}

const BANNER_TONES = {
  info: { icon: 'info', className: 'border-outline-variant bg-surface-container-low text-on-surface', iconClass: 'text-on-surface-variant' },
  warning: { icon: 'warning', className: 'border-transparent bg-warning-container text-on-warning-container', iconClass: 'text-warning' },
  error: { icon: 'error', className: 'border-transparent bg-error-container text-on-error-container', iconClass: 'text-error' },
  success: { icon: 'check_circle', className: 'border-transparent bg-success-container text-on-success-container', iconClass: 'text-success' },
} as const satisfies Record<string, { icon: MaterialSymbol; className: string; iconClass: string }>;

/** A callout banner, e.g. the "Simulated bank confirmation" notice on Clearing. */
export function Banner({ tone = 'info', title, children, className }: { tone?: keyof typeof BANNER_TONES; title?: ReactNode; children?: ReactNode; className?: string }) {
  return (
    <div role={tone === 'error' ? 'alert' : 'note'} className={cn('flex items-start gap-2.5 rounded-md border px-3.5 py-3', BANNER_TONES[tone].className, className)}>
      <Icon name={BANNER_TONES[tone].icon} size={18} className={cn('mt-px', BANNER_TONES[tone].iconClass)} />
      <div className="min-w-0 text-body-md">
        {title && <p className="font-label text-label-lg">{title}</p>}
        {children}
      </div>
    </div>
  );
}

/** Monospaced identifier (references, journal IDs, version tags). */
export function Mono({ children, className, title }: { children: ReactNode; className?: string; title?: string }) {
  return (
    <span title={title} className={cn('whitespace-nowrap font-mono text-mono-md', className)}>
      {children}
    </span>
  );
}

/** An on/off switch with a visible label (payout eligibility, synthetic flag). */
export function Switch({ checked, onChange, label, description, disabled }: { checked: boolean; onChange: (value: boolean) => void; label: ReactNode; description?: ReactNode; disabled?: boolean }) {
  return (
    <label className={cn('flex items-center justify-between gap-4 rounded-md border border-outline-variant px-3.5 py-3', disabled ? 'opacity-60' : 'cursor-pointer')}>
      <span className="min-w-0">
        <span className="block font-label text-label-lg text-on-surface">{label}</span>
        {description && <span className="block text-body-sm text-on-surface-variant">{description}</span>}
      </span>
      <input type="checkbox" role="switch" className="peer sr-only" checked={checked} disabled={disabled} onChange={(event) => onChange(event.target.checked)} />
      <span
        aria-hidden="true"
        className={cn(
          'relative h-5 w-9 shrink-0 rounded-full transition-colors duration-state-change peer-focus-visible:outline peer-focus-visible:outline-2 peer-focus-visible:outline-primary',
          checked ? 'bg-primary' : 'bg-surface-container-highest',
        )}
      >
        <span className={cn('absolute top-0.5 h-4 w-4 rounded-full bg-surface-container-lowest shadow-segment transition-transform duration-state-change', checked ? 'translate-x-[18px]' : 'translate-x-0.5')} />
      </span>
    </label>
  );
}
