import { Spinner } from '@/components/ui/Spinner';

/** Shown while a page's code loads on its first visit. */
export function RouteFallback() {
  return (
    <div role="status" aria-label="Loading page" className="flex min-h-[50vh] items-center justify-center text-primary">
      <Spinner size={28} />
    </div>
  );
}
