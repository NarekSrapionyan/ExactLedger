import { cn } from '@/lib/cn';

/** A small indeterminate spinner in the current text colour. */
export function Spinner({ size = 18, className }: { size?: number; className?: string }) {
  return (
    <span
      role="presentation"
      className={cn('inline-block animate-spin rounded-full border-2 border-current border-r-transparent', className)}
      style={{ width: size, height: size }}
    />
  );
}
