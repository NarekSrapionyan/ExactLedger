import { can, type Permission } from '@/lib/roles';

interface OperationInfo {
  label: string;
  /** The page of the audited record, and the permission needed to open it. */
  target?: { path: (id: string) => string; permission: Permission };
}

const OPERATIONS: Readonly<Record<string, OperationInfo>> = {
  'settlement.created': { label: 'Settlement posted', target: { path: (id) => `/settlements/${id}`, permission: 'readSettlement' } },
  'settlement.refunded': { label: 'Settlement refunded', target: { path: (id) => `/settlements/${id}`, permission: 'readSettlement' } },
  'escrow.released': { label: 'Escrow hold released', target: { path: (id) => `/escrow/holds/${id}`, permission: 'readBalancesAndPayouts' } },
  'escrow.release-run': { label: 'Scheduled escrow release run' },
  'clearing.batch.prepared': { label: 'Clearing batch prepared', target: { path: (id) => `/clearing/${id}`, permission: 'runClearing' } },
  'clearing.batch.exported': { label: 'Payout file exported', target: { path: (id) => `/clearing/${id}`, permission: 'runClearing' } },
  'clearing.batch.confirmed': { label: 'Batch confirmed by bank statement', target: { path: (id) => `/clearing/${id}`, permission: 'runClearing' } },
  'party.registered': { label: 'Participant registered', target: { path: (id) => `/admin/participants/${id}`, permission: 'readConfiguration' } },
  'profile.draft-saved': { label: 'Fee profile draft saved', target: { path: (id) => `/admin/profiles/${id}/view`, permission: 'readConfiguration' } },
  'profile.published': { label: 'Fee profile published', target: { path: (id) => `/admin/profiles/${id}/view`, permission: 'readConfiguration' } },
  'rule.draft-saved': { label: 'Regional rule draft saved', target: { path: (id) => `/admin/rules/${id}/view`, permission: 'readConfiguration' } },
  'rule.published': { label: 'Regional rule published', target: { path: (id) => `/admin/rules/${id}/view`, permission: 'readConfiguration' } },
  'region.created': { label: 'Region added' },
  'deduction-type.created': { label: 'Deduction type added' },
  'report.exported': { label: 'Report exported' },
  'journal.posted': { label: 'Journal entry posted' },
  'identity.seeded': { label: 'Sign-in identity seeded' },
};

/** "Settlement posted" for "settlement.created"; unknown operations are shown as they are. */
export function operationLabel(operation: string): string {
  return OPERATIONS[operation]?.label ?? operation;
}

/** The page of an audited record when the roles may open it, else null. */
export function targetPath(operation: string, targetId: string, roles: readonly string[]): string | null {
  const target = OPERATIONS[operation]?.target;
  return target && can(roles, target.permission) ? target.path(targetId) : null;
}
