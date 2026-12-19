import { describe, expect, it } from 'vitest';
import { pageSummary, parseTotalCount } from './paged';

describe('paged lists', () => {
  it('reads X-Total-Count only when it is a whole number', () => {
    expect(parseTotalCount('57')).toBe(57);
    expect(parseTotalCount(undefined)).toBeNull();
    expect(parseTotalCount('5.5')).toBeNull();
    expect(parseTotalCount('-1')).toBeNull();
  });

  it('summarises a page with or without the total', () => {
    expect(pageSummary(20, 20, 57, 'holds')).toBe('Showing 21–40 of 57 holds');
    expect(pageSummary(0, 3, null, 'batches')).toBe('Batches 1–3');
    expect(pageSummary(40, 0, 40, 'batches')).toBe('No more batches');
  });
});
