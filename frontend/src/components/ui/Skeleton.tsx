import { cn } from '@/lib/cn';

/** A neutral placeholder block while data loads. */
export function Skeleton({ className }: { className?: string }) {
  return <span aria-hidden="true" className={cn('block animate-pulse rounded bg-surface-container', className)} />;
}

/** Placeholder rows for a table that is loading. */
export function TableSkeleton({ rows = 5, columns = 4 }: { rows?: number; columns?: number }) {
  return (
    <div role="status" aria-label="Loading" className="divide-y divide-outline-variant">
      {Array.from({ length: rows }, (_, row) => (
        <div key={row} className="flex items-center gap-6 px-5 py-4">
          {Array.from({ length: columns }, (_, column) => (
            <Skeleton key={column} className={cn('h-4', column === columns - 1 ? 'ml-auto w-24' : 'w-full max-w-[140px]')} />
          ))}
        </div>
      ))}
    </div>
  );
}

/** Placeholder for a KPI card. */
export function KpiSkeleton({ className }: { className?: string }) {
  return (
    <div role="status" aria-label="Loading" className={cn('rounded-lg border border-outline-variant bg-surface-container-lowest p-5 shadow-card', className)}>
      <Skeleton className="h-4 w-32" />
      <Skeleton className="mt-4 h-8 w-48" />
      <Skeleton className="mt-3 h-4 w-24" />
    </div>
  );
}
