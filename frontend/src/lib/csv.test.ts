import { describe, expect, it } from 'vitest';
import { parseCsv } from './csv';

describe('parseCsv', () => {
  it('reads CRLF rows, quoted fields and doubled quotes', () => {
    const text = 'reference,currency,amount,source\r\nPO-1,USD,20.22,SYNTHETIC\r\n"PO-2, ""B""",USD,403.66,SYNTHETIC\r\n';
    expect(parseCsv(text)).toEqual([
      ['reference', 'currency', 'amount', 'source'],
      ['PO-1', 'USD', '20.22', 'SYNTHETIC'],
      ['PO-2, "B"', 'USD', '403.66', 'SYNTHETIC'],
    ]);
  });

  it('keeps a final row without a line break', () => {
    expect(parseCsv('a,b\n1,2')).toEqual([['a', 'b'], ['1', '2']]);
  });
});
