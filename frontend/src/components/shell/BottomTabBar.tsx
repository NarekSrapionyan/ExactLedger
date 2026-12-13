import { useState } from 'react';
import { NavLink, useLocation } from 'react-router';
import { useAuth, useIdentity } from '@/features/auth/authContext';
import { cn } from '@/lib/cn';
import { roleLabel } from '@/lib/roles';
import { Dialog } from '../ui/Dialog';
import { Icon } from '../ui/Icon';
import { navigationFor, PERSONAL_ITEMS } from './navigation';

const TAB = 'flex flex-1 flex-col items-center justify-center gap-1 font-label text-[11px] leading-none transition-colors duration-state-change';

/**
 * Mobile navigation (<1024px): up to four tabs plus "More", which holds the remaining pages and
 * sign out (README: "More" holds Clearing batches, Audit history, Administration and Sign out).
 */
export function BottomTabBar() {
  const identity = useIdentity();
  const { signOut } = useAuth();
  const { pathname } = useLocation();
  const [moreOpen, setMoreOpen] = useState(false);
  const items = navigationFor(identity.roles);
  // Mobile design: the tabs are Overview, Settlements, Escrow and Reports; Clearing batches and the
  // admin pages live under "More".
  const tabs = items.filter((item) => !item.admin && item.to !== '/clearing').slice(0, 4);
  const more = [...items.filter((item) => !tabs.includes(item)), ...PERSONAL_ITEMS];
  const moreActive = more.some((item) => pathname.startsWith(item.to) && item.to !== '/');

  return (
    <>
      <nav
        aria-label="Main"
        className="fixed inset-x-0 bottom-0 z-30 flex h-[calc(theme(spacing.tabbar)+env(safe-area-inset-bottom))] border-t border-outline-variant bg-surface-container-lowest pb-[env(safe-area-inset-bottom)] lg:hidden"
      >
        {tabs.map((item) => (
          <NavLink
            key={item.to}
            to={item.to}
            end={item.to === '/'}
            className={({ isActive }) => cn(TAB, isActive ? 'text-on-surface' : 'text-outline')}
          >
            {({ isActive }) => (
              <>
                <Icon name={item.icon} size={22} filled={isActive} />
                <span className="max-w-[72px] truncate">{item.label.split(' ')[0]}</span>
              </>
            )}
          </NavLink>
        ))}
        <button type="button" onClick={() => setMoreOpen(true)} className={cn(TAB, moreActive ? 'text-on-surface' : 'text-outline')}>
          <Icon name="more_horiz" size={22} />
          <span>More</span>
        </button>
      </nav>
      <Dialog open={moreOpen} onClose={() => setMoreOpen(false)} title="More" description={`${identity.username} · ${roleLabel(identity.roles)}`}>
        <ul className="-mx-2 flex flex-col pb-2">
          {more.map((item) => (
            <li key={item.to}>
              <NavLink to={item.to} onClick={() => setMoreOpen(false)} className="flex h-11 items-center gap-3 rounded px-2 font-label text-label-lg text-on-surface hover:bg-surface-container-low">
                <Icon name={item.icon} size={18} className="text-on-surface-variant" />
                {item.label}
              </NavLink>
            </li>
          ))}
          <li>
            <button type="button" onClick={signOut} className="flex h-11 w-full items-center gap-3 rounded px-2 font-label text-label-lg text-error hover:bg-error-container">
              <Icon name="logout" size={18} />
              Sign out
            </button>
          </li>
        </ul>
      </Dialog>
    </>
  );
}
