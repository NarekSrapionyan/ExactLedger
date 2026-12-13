import { Outlet } from 'react-router';
import { BottomTabBar } from './BottomTabBar';
import { MobileTopBar } from './MobileTopBar';
import { Sidebar } from './Sidebar';

/** Authenticated layout: sidebar on desktop; top bar and bottom tab bar on smaller screens. */
export function AppLayout() {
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
    </div>
  );
}
