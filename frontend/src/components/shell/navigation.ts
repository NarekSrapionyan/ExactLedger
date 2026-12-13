import type { MaterialSymbol } from 'material-symbols';
import { can, isPayeeOnly } from '@/lib/roles';

export interface NavItem {
  to: string;
  label: string;
  icon: MaterialSymbol;
  /** Shown in the "Operations & admin" group of the sidebar. */
  admin?: boolean;
}

/**
 * Navigation is driven by the identity's roles: each item appears only when the backend grants
 * the read it needs (README: "The sidebar is driven by role").
 */
export function navigationFor(roles: readonly string[]): NavItem[] {
  if (isPayeeOnly(roles)) {
    return [
      { to: '/', label: 'Overview', icon: 'account_balance_wallet' },
      { to: '/settlements', label: 'Settlements', icon: 'receipt_long' },
      { to: '/escrow', label: 'Escrow', icon: 'lock_clock' },
      { to: '/statements', label: 'Statements', icon: 'description' },
    ];
  }
  const items: NavItem[] = [];
  // Roles with balances get the financial overview; every other role gets its workspace home.
  items.push(can(roles, 'readBalancesAndPayouts') ? { to: '/', label: 'Overview', icon: 'account_balance_wallet' } : { to: '/', label: 'Home', icon: 'home' });
  if (can(roles, 'readSettlement')) items.push({ to: '/settlements', label: 'Settlements', icon: 'receipt_long' });
  if (can(roles, 'readBalancesAndPayouts')) items.push({ to: '/escrow', label: 'Escrow', icon: 'lock_clock' });
  if (can(roles, 'runClearing')) items.push({ to: '/clearing', label: 'Clearing & payouts', icon: 'account_balance' });
  if (can(roles, 'readBalancesAndPayouts')) items.push({ to: '/reports', label: 'Reports', icon: 'summarize' });
  if (can(roles, 'readConfiguration')) items.push({ to: '/admin', label: 'Administration', icon: 'admin_panel_settings', admin: true });
  if (can(roles, 'readAudit')) items.push({ to: '/audit', label: 'Audit history', icon: 'history', admin: true });
  return items;
}

/** Pages every signed-in identity has, shown at the bottom of the sidebar and under "More". */
export const HELP_ITEM: NavItem = { to: '/help', label: 'Help', icon: 'help' };
export const PERSONAL_ITEMS: readonly NavItem[] = [HELP_ITEM, { to: '/account', label: 'Your account', icon: 'person' }];

/** Where a role lands after sign-in: its home page. */
export function homePathFor(roles: readonly string[]): string {
  return navigationFor(roles)[0]?.to ?? '/no-access';
}
