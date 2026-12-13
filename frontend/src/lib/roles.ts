/**
 * Role-based capabilities. Mirrors the backend's permission matrix
 * (backend/src/el.Application/Security/Permissions.cs and ADR 0010) so the interface only offers
 * what the API will allow. The API still enforces every rule; this only shapes the UI.
 */

export const ROLES = ['Integrator', 'FinanceOperator', 'ConfigurationAdministrator', 'Payee', 'Auditor', 'Scheduler'] as const;
export type Role = (typeof ROLES)[number];

export type Permission =
  | 'submitTradeOrRefund'
  | 'readSettlement'
  | 'readBalancesAndPayouts'
  | 'readLedger'
  | 'readConfiguration'
  | 'manageConfiguration'
  | 'publishConfiguration'
  | 'releaseEscrow'
  | 'runClearing'
  | 'confirmSimulatedBank'
  | 'readAudit';

const GRANTS: Readonly<Record<Permission, readonly Role[]>> = {
  submitTradeOrRefund: ['Integrator'],
  readSettlement: ['Integrator', 'FinanceOperator', 'ConfigurationAdministrator', 'Payee', 'Auditor'],
  readBalancesAndPayouts: ['FinanceOperator', 'Payee', 'Auditor'],
  readLedger: ['FinanceOperator', 'Auditor'],
  // GET /v1/regions, /rules, /fee-profiles, /parties, /accounts (KnowledgeEndpoints ReadPolicy).
  readConfiguration: ['ConfigurationAdministrator', 'Auditor'],
  manageConfiguration: ['ConfigurationAdministrator'],
  publishConfiguration: ['ConfigurationAdministrator'],
  releaseEscrow: ['FinanceOperator', 'Scheduler'],
  runClearing: ['FinanceOperator', 'Scheduler'],
  confirmSimulatedBank: ['FinanceOperator'],
  readAudit: ['FinanceOperator', 'ConfigurationAdministrator', 'Auditor'],
};

const LABELS: Readonly<Record<Role, string>> = {
  Integrator: 'Integrator',
  FinanceOperator: 'Finance operator',
  ConfigurationAdministrator: 'Configuration administrator',
  Payee: 'Payee',
  Auditor: 'Auditor',
  Scheduler: 'Scheduler',
};

export function isRole(value: string): value is Role {
  return (ROLES as readonly string[]).includes(value);
}

export function can(roles: readonly string[], permission: Permission): boolean {
  return GRANTS[permission].some((role) => roles.includes(role));
}

/** "Finance operator", or "Configuration administrator + Finance operator" for combined roles. */
export function roleLabel(roles: readonly string[]): string {
  const known = roles.filter(isRole).map((role) => LABELS[role]);
  return known.length > 0 ? known.join(' + ') : 'Signed in';
}

/** What each permission lets a person do, in plain words (account page and help). */
export const PERMISSION_INFO: Readonly<Record<Permission, string>> = {
  submitTradeOrRefund: 'Submit trades for settlement and refund them in full',
  readSettlement: 'Open settlements and their calculation',
  readBalancesAndPayouts: 'See escrow holds, balances, payouts and statements',
  readLedger: 'Read the ledger: trial balance, journal register and account balances',
  readConfiguration: 'See participants, fee profiles and regional rules',
  manageConfiguration: 'Register participants and edit configuration drafts',
  publishConfiguration: 'Publish configuration versions',
  releaseEscrow: 'Release escrow holds that are due',
  runClearing: 'Prepare and export daily clearing batches',
  confirmSimulatedBank: 'Confirm batches with a simulated bank statement',
  readAudit: 'Read the audit history',
};

export const PERMISSIONS = Object.keys(PERMISSION_INFO) as Permission[];

/** A Payee-only identity sees its own allocations and the payee navigation. */
export function isPayeeOnly(roles: readonly string[]): boolean {
  return roles.includes('Payee') && !can(roles, 'readLedger') && !can(roles, 'readConfiguration');
}

export type ReportKind =
  | 'trial-balance'
  | 'account-balances'
  | 'journal-register'
  | 'payee-statement'
  | 'payout-instructions'
  | 'batch-summary';

/** Report kinds the roles may read (backend reports.md access table). */
export function reportKindsFor(roles: readonly string[]): ReportKind[] {
  const ledger = can(roles, 'readLedger');
  const balances = can(roles, 'readBalancesAndPayouts');
  const kinds: ReportKind[] = [];
  if (ledger) kinds.push('trial-balance');
  if (balances) kinds.push('account-balances');
  if (ledger) kinds.push('journal-register');
  if (balances) kinds.push('payee-statement', 'payout-instructions');
  if (ledger) kinds.push('batch-summary');
  return kinds;
}
