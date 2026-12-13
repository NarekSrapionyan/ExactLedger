import type { ReactNode } from 'react';
import { Button } from './Button';

interface PaginationProps {
  summary: ReactNode;
  hasPrevious: boolean;
  hasNext: boolean;
  onPrevious: () => void;
  onNext: () => void;
  loading?: boolean;
}

/** "Showing 1–20 of …" with Previous / Next, under a table. */
export function Pagination({ summary, hasPrevious, hasNext, onPrevious, onNext, loading }: PaginationProps) {
  return (
    <nav aria-label="Pagination" className="flex flex-wrap items-center justify-between gap-3 border-t border-outline-variant px-5 py-3">
      <p className="text-body-sm text-on-surface-variant tnum">{summary}</p>
      <div className="flex gap-2">
        <Button variant="outline" size="sm" disabled={!hasPrevious || loading} onClick={onPrevious}>
          Previous
        </Button>
        <Button variant="outline" size="sm" disabled={!hasNext || loading} onClick={onNext}>
          Next
        </Button>
      </div>
    </nav>
  );
}
