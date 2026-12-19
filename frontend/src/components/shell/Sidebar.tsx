import { NavLink } from 'react-router';
import { useAuth, useIdentity, usePermission } from '@/features/auth/authContext';
import { useEscrowCounts } from '@/features/escrow/useEscrowCounts';
import { cn } from '@/lib/cn';
import { initials } from '@/lib/format';
import { roleLabel } from '@/lib/roles';
import { IconButton } from '../ui/Button';
import { Icon } from '../ui/Icon';
import { Logo } from './Logo';
import { HELP_ITEM, navigationFor, type NavItem } from './navigation';
import { WinterToggle } from '@/features/winter/WinterToggle';
import { ThemeToggle } from './ThemeToggle';

const LINK = 'flex h-8 items-center gap-2.5 rounded px-2.5 font-label text-label-lg transition-colors duration-state-change';

function SidebarLink({ item, badge = 0 }: { item: NavItem; badge?: number }) {
  return (
    <NavLink
      to={item.to}
      end={item.to === '/'}
      className={({ isActive }) =>
        cn(LINK, isActive ? 'bg-surface-container-high text-on-surface' : 'text-on-surface-variant hover:bg-surface-container hover:text-on-surface')
      }
    >
      <Icon name={item.icon} size={18} />
      <span className="flex-1 truncate">{item.label}</span>
      {badge > 0 && (
        <span className="tnum rounded bg-warning-container px-1.5 text-label-sm leading-5 text-on-warning-container" aria-label={`${badge} due`}>
          {badge}
        </span>
      )}
    </NavLink>
  );
}

/** Desktop sidebar (≥1024px): logo, role-driven navigation and the signed-in user. */
export function Sidebar() {
  const identity = useIdentity();
  const { signOut } = useAuth();
  const items = navigationFor(identity.roles);
  const main = items.filter((item) => !item.admin);
  const admin = items.filter((item) => item.admin);
  // Due-count badge on Escrow for the roles that release holds.
  const canRelease = usePermission('releaseEscrow');
  const canRead = usePermission('readBalancesAndPayouts');
  const showDue = canRelease && canRead;
  const counts = useEscrowCounts(undefined, showDue);
  const due = showDue ? (counts.data?.due ?? 0) : 0;
  const role = roleLabel(identity.roles);

  return (
    <aside className="fixed inset-y-0 left-0 z-30 hidden w-sidebar flex-col border-r border-outline-variant bg-background lg:flex">
      <div className="flex h-14 items-center px-4">
        <Logo />
      </div>
      <div className="flex-1 overflow-y-auto px-2 pt-2">
        <nav className="flex flex-col gap-px" aria-label="Main">
          {main.map((item) => <SidebarLink key={item.to} item={item} badge={item.to === '/escrow' ? due : 0} />)}
        </nav>
        {admin.length > 0 && (
          <>
            <p className="mb-1 mt-6 px-2.5 text-label-sm text-outline">Administration</p>
            <nav className="flex flex-col gap-px" aria-label="Administration">
              {admin.map((item) => <SidebarLink key={item.to} item={item} />)}
            </nav>
          </>
        )}
      </div>
      <div className="px-2 pb-3">
        <div className="mb-2 flex items-center gap-1">
          <nav aria-label="Help" className="flex flex-1 flex-col">
            <SidebarLink item={HELP_ITEM} />
          </nav>
          <WinterToggle className="h-8 w-8" />
          <ThemeToggle className="h-8 w-8" />
        </div>
        <div className="flex items-center gap-1 border-t border-outline-variant pt-3">
          <NavLink
            to="/account"
            title={`${identity.username} · ${role}`}
            className={({ isActive }) =>
              cn('flex min-w-0 flex-1 items-center gap-2.5 rounded px-2 py-1.5 transition-colors duration-state-change', isActive ? 'bg-surface-container-high' : 'hover:bg-surface-container')
            }
          >
            <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-surface-container-highest text-label-sm text-on-surface">
              {initials(identity.username)}
            </span>
            <span className="min-w-0 flex-1 leading-tight">
              <span className="block truncate text-label-md text-on-surface">{identity.username}</span>
              <span className="block truncate text-[11.5px] text-on-surface-variant">{role}</span>
            </span>
          </NavLink>
          <IconButton icon="logout" label="Sign out" onClick={signOut} className="h-8 w-8" />
        </div>
      </div>
    </aside>
  );
}
