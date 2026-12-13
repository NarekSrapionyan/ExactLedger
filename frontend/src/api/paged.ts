import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { http } from './http';

/** One page of a list endpoint and the total the API reports in X-Total-Count (null when absent). */
export interface PagedList<T> {
  items: T[];
  total: number | null;
}

export function parseTotalCount(header: unknown): number | null {
  if (typeof header !== 'string' || !/^\d+$/.test(header.trim())) {
    return null;
  }
  return Number(header.trim());
}

/**
 * GET a paged list with its X-Total-Count header. The generated client returns only the body,
 * so the few lists that show "of N" read the header here.
 */
export async function readPagedList<T>(url: string, params: Record<string, unknown>, signal?: AbortSignal): Promise<PagedList<T>> {
  const response = await http.get<T[]>(url, { params, signal });
  return { items: response.data, total: parseTotalCount(response.headers['x-total-count']) };
}

/** A page of `url` with its total; the previous page stays visible while the next one loads. */
export function usePagedList<T>(url: string, params: { offset: number; limit: number } & Record<string, unknown>, enabled = true) {
  return useQuery({
    queryKey: [url, params, 'paged'],
    queryFn: ({ signal }) => readPagedList<T>(url, params, signal),
    placeholderData: keepPreviousData,
    enabled,
  });
}

/** "Showing 21–40 of 57 holds", or "Holds 21–40" when the total is unknown. */
export function pageSummary(offset: number, shown: number, total: number | null, noun: string): string {
  if (shown === 0) {
    return `No more ${noun}`;
  }
  const range = `${(offset + 1).toLocaleString('en-US')}–${(offset + shown).toLocaleString('en-US')}`;
  return total === null ? `${noun[0]?.toUpperCase() ?? ''}${noun.slice(1)} ${range}` : `Showing ${range} of ${total.toLocaleString('en-US')} ${noun}`;
}
