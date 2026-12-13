import { useIsFetching, useQueryClient } from '@tanstack/react-query';
import { cn } from '@/lib/cn';
import { Icon } from './Icon';

const time = new Intl.DateTimeFormat('en-US', { timeZone: 'UTC', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' });

/**
 * Reloads the data on the current page and shows when it was last loaded (UTC). The ledger
 * changes while a page is open (other users post trades and run batches), so this avoids a
 * full browser reload.
 */
export function RefreshButton() {
  const queryClient = useQueryClient();
  // Re-renders whenever a request starts or ends, so the time below stays current.
  const fetching = useIsFetching() > 0;
  const loadedAt = Math.max(0, ...queryClient.getQueryCache().findAll({ type: 'active' }).map((query) => query.state.dataUpdatedAt));

  const updated = loadedAt > 0 ? `Updated ${time.format(loadedAt)} UTC` : '';
  return (
    <button
      type="button"
      onClick={() => void queryClient.invalidateQueries({ refetchType: 'active' })}
      disabled={fetching}
      aria-label={`Refresh data${updated ? ` (${updated})` : ''}`}
      title={fetching ? 'Updating…' : `Refresh · ${updated}`}
      className="hidden h-9 items-center gap-2 rounded border border-outline-variant bg-surface-container-lowest px-3 text-label-md text-on-surface-variant shadow-card transition-colors duration-state-change hover:bg-surface-container-low hover:text-on-surface disabled:cursor-wait sm:inline-flex"
    >
      <Icon name="refresh" size={16} className={cn(fetching && 'animate-spin')} />
      <span className="tnum hidden xl:inline" aria-live="polite">{fetching ? 'Updating…' : updated.replace('Updated ', '')}</span>
    </button>
  );
}
