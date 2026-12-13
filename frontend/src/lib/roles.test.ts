import { describe, expect, it } from 'vitest';
import { homePathFor, navigationFor } from '@/components/shell/navigation';
import { can, isPayeeOnly, reportKindsFor, roleLabel } from './roles';

const paths = (roles: string[]) => navigationFor(roles).map((item) => item.to);

describe('permission matrix (backend Permissions.cs)', () => {
  it('lets only integrators submit trades and refunds', () => {
    expect(can(['Integrator'], 'submitTradeOrRefund')).toBe(true);
    expect(can(['FinanceOperator'], 'submitTradeOrRefund')).toBe(false);
  });

  it('keeps bank confirmation with the finance operator, not the scheduler', () => {
    expect(can(['FinanceOperator'], 'confirmSimulatedBank')).toBe(true);
    expect(can(['Scheduler'], 'confirmSimulatedBank')).toBe(false);
    expect(can(['Scheduler'], 'runClearing')).toBe(true);
  });

  it('grants a union for combined roles', () => {
    const demoAdmin = ['ConfigurationAdministrator', 'FinanceOperator'];
    expect(can(demoAdmin, 'manageConfiguration')).toBe(true);
    expect(can(demoAdmin, 'readLedger')).toBe(true);
    expect(roleLabel(demoAdmin)).toBe('Configuration administrator + Finance operator');
  });
});

describe('navigation by role', () => {
  it('gives the finance operator the operator sidebar', () => {
    expect(paths(['FinanceOperator'])).toEqual(['/', '/settlements', '/escrow', '/clearing', '/reports', '/audit']);
  });

  it('gives a payee the four payee pages', () => {
    expect(isPayeeOnly(['Payee'])).toBe(true);
    expect(paths(['Payee'])).toEqual(['/', '/settlements', '/escrow', '/statements']);
  });

  it('gives roles without balances a workspace home first', () => {
    expect(homePathFor(['Integrator'])).toBe('/');
    expect(navigationFor(['Integrator'])[0]).toMatchObject({ to: '/', label: 'Home' });
    expect(paths(['Integrator'])).toEqual(['/', '/settlements']);
    expect(paths(['Scheduler'])).toEqual(['/', '/clearing']);
    expect(paths(['ConfigurationAdministrator'])).toContain('/admin');
  });
});

describe('report kinds', () => {
  it('limits ledger reports to finance and audit', () => {
    expect(reportKindsFor(['Payee'])).toEqual(['account-balances', 'payee-statement', 'payout-instructions']);
    expect(reportKindsFor(['Auditor'])).toContain('trial-balance');
    expect(reportKindsFor(['Integrator'])).toEqual([]);
  });
});
