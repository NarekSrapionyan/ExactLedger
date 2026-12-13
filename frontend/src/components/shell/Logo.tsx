import { cn } from '@/lib/cn';

/** The ExactLedger mark: two equal bars, debits equal credits. Follows the theme's ink colour. */
export function LogoMark({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true" className={cn('h-6 w-6 shrink-0', className)}>
      <rect width="24" height="24" rx="6" className="fill-on-surface" />
      <rect x="6" y="8" width="12" height="2.6" rx="1.3" className="fill-background" />
      <rect x="6" y="13.4" width="12" height="2.6" rx="1.3" className="fill-background" />
    </svg>
  );
}

/** ExactLedger mark and wordmark. */
export function Logo({ className }: { className?: string }) {
  return (
    <div className={cn('flex items-center gap-2.5', className)}>
      <LogoMark />
      <span className="text-[15px] font-semibold tracking-[-0.2px] text-on-surface">ExactLedger</span>
    </div>
  );
}
