import { lazy, Suspense } from 'react';
import { Outlet } from 'react-router';
import { useWinterGreeting } from '@/features/winter/winterState';
import { BottomTabBar } from './BottomTabBar';
import { MobileTopBar } from './MobileTopBar';
import { Sidebar } from './Sidebar';

// Loaded only when someone starts the winter greeting.
const WinterGreeting = lazy(async () => ({ default: (await import('@/features/winter/WinterGreeting')).WinterGreeting }));

/** Authenticated layout: sidebar on desktop; top bar and bottom tab bar on smaller screens. */
export function AppLayout() {
  const winter = useWinterGreeting();
  return (
    <div className="min-h-screen">
      <a href="#content" className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:rounded focus:bg-primary focus:px-4 focus:py-2 focus:text-on-primary">
        Skip to content
      </a>
      <Sidebar />
      <MobileTopBar />
      <div id="content" className="lg:pl-sidebar">
        <Outlet />
      </div>
      <BottomTabBar />
      {winter && (
        <Suspense fallback={null}>
          <WinterGreeting />
        </Suspense>
      )}
    </div>
  );
}
