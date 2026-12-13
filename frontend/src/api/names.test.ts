import { describe, expect, it, vi } from 'vitest';
import type { DisplayName } from './generated/model';
import { createNameLoader, MAX_IDS_PER_LOOKUP } from './names';

const id = (index: number) => `00000000-0000-0000-0000-${String(index).padStart(12, '0')}`;

describe('name loader', () => {
  it('reads the IDs asked for together in one request and omits duplicates', async () => {
    const read = vi.fn((ids: string[]) => Promise.resolve<DisplayName[]>(ids.map((item) => ({ id: item, name: `Name ${item.slice(-1)}` }))));
    const load = createNameLoader(read);

    const names = await Promise.all([load(id(1)), load(id(2)), load(id(1).toUpperCase())]);

    expect(read).toHaveBeenCalledTimes(1);
    expect(read).toHaveBeenCalledWith([id(1), id(2)]);
    expect(names).toEqual(['Name 1', 'Name 2', 'Name 1']);
  });

  it('splits large lookups and resolves hidden IDs to null', async () => {
    const read = vi.fn((ids: string[]) => Promise.resolve<DisplayName[]>(ids.slice(1).map((item) => ({ id: item, name: 'Visible' }))));
    const load = createNameLoader(read);

    const names = await Promise.all(Array.from({ length: MAX_IDS_PER_LOOKUP + 1 }, (_, index) => load(id(index))));

    expect(read).toHaveBeenCalledTimes(2);
    expect(read.mock.calls[0]?.[0]).toHaveLength(MAX_IDS_PER_LOOKUP);
    expect(names[0]).toBeNull();
    expect(names[1]).toBe('Visible');
  });

  it('rejects every waiter of a failed request', async () => {
    const load = createNameLoader(() => Promise.reject(new Error('offline')));

    await expect(load(id(1))).rejects.toThrow('offline');
  });
});
