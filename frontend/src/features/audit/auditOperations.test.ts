import { describe, expect, it } from 'vitest';
import { operationLabel, targetPath } from './auditOperations';

const id = '7ea2f057-b0cb-4bfb-b8f7-ec3607a4485a';

describe('audit operations', () => {
  it('labels known operations and keeps unknown ones', () => {
    expect(operationLabel('settlement.refunded')).toBe('Settlement refunded');
    expect(operationLabel('something.new')).toBe('something.new');
  });

  it('links a target only when the role may open its page', () => {
    expect(targetPath('escrow.released', id, ['FinanceOperator'])).toBe(`/escrow/holds/${id}`);
    expect(targetPath('escrow.released', id, ['ConfigurationAdministrator'])).toBeNull();
    expect(targetPath('profile.published', id, ['Auditor'])).toBe(`/admin/profiles/${id}/view`);
    expect(targetPath('clearing.batch.prepared', id, ['Auditor'])).toBeNull();
    expect(targetPath('region.created', 'EU-CENTRAL', ['Auditor'])).toBeNull();
  });
});
