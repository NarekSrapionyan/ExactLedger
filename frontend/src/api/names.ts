import { queryOptions, useQuery } from '@tanstack/react-query';
import { readUserNames } from './generated/endpoints/audit/audit';
import type { DisplayName } from './generated/model';
import { readPartyNames } from './generated/endpoints/participants/participants';

/** The API's maximum number of IDs per name lookup. */
export const MAX_IDS_PER_LOOKUP = 100;
const GUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const NAME_STALE_TIME = 10 * 60_000;

export function isGuid(value: string | null | undefined): value is string {
  // The API rejects the empty GUID, which would fail every ID read with it.
  return Boolean(value && GUID.test(value) && !/^[0-]+$/.test(value));
}

interface Waiter {
  resolve: (name: string | null) => void;
  reject: (error: unknown) => void;
}

/**
 * Collects the IDs asked for in one tick and reads their names with as few requests as possible
 * (at most 100 IDs each). Resolves to null for an ID the API omits: unknown, or not visible to the
 * signed-in role.
 */
export function createNameLoader(read: (ids: string[]) => Promise<DisplayName[]>): (id: string) => Promise<string | null> {
  let queue = new Map<string, Waiter[]>();
  let scheduled = false;

  const flush = () => {
    const batch = queue;
    queue = new Map();
    scheduled = false;
    const ids = [...batch.keys()];
    for (let start = 0; start < ids.length; start += MAX_IDS_PER_LOOKUP) {
      const chunk = ids.slice(start, start + MAX_IDS_PER_LOOKUP);
      read(chunk).then(
        (names) => {
          const byId = new Map(names.map((item) => [item.id.toLowerCase(), item.name]));
          chunk.forEach((id) => batch.get(id)?.forEach((waiter) => waiter.resolve(byId.get(id) ?? null)));
        },
        (error: unknown) => chunk.forEach((id) => batch.get(id)?.forEach((waiter) => waiter.reject(error))),
      );
    }
  };

  return (id) =>
    new Promise((resolve, reject) => {
      const key = id.toLowerCase();
      queue.set(key, [...(queue.get(key) ?? []), { resolve, reject }]);
      if (!scheduled) {
        scheduled = true;
        setTimeout(flush, 0);
      }
    });
}

const loadPartyName = createNameLoader((ids) => readPartyNames({ ids: ids.join(',') }));
const loadUserName = createNameLoader((ids) => readUserNames({ ids: ids.join(',') }));

/** Query options for one participant's name (GET /v1/parties/names); data is null when hidden. */
export function partyNameQueryOptions(id: string, enabled = true) {
  return queryOptions({
    queryKey: ['names', 'party', id.toLowerCase()],
    queryFn: () => loadPartyName(id),
    enabled: enabled && isGuid(id),
    staleTime: NAME_STALE_TIME,
  });
}

/** A participant's name, or null when the role may not see it. */
export function usePartyName(id: string | null | undefined, enabled = true) {
  return useQuery(partyNameQueryOptions(id ?? '', enabled));
}

/**
 * A user's name (GET /v1/users/names, audit readers only). Pass enabled=false for other roles:
 * the API rejects them.
 */
export function useUserName(id: string | null | undefined, enabled = true) {
  const key = id ?? '';
  return useQuery({
    queryKey: ['names', 'user', key.toLowerCase()],
    queryFn: () => loadUserName(key),
    enabled: enabled && isGuid(key),
    staleTime: NAME_STALE_TIME,
  });
}
