import type { ReactNode } from 'react';
import { cn } from '@/lib/cn';
import { Breadcrumbs, type Crumb } from '../ui/Layout';
import { RefreshButton } from '../ui/RefreshButton';

interface PageProps {
  title: ReactNode;
  /** A short muted line under the title, e.g. a reference or what the page is for. */
  subtitle?: ReactNode;
  /** The parent pages of a detail page, shown above the title ("Settlements / STL-…"). */
  breadcrumbs?: readonly Crumb[];
  actions?: ReactNode;
  children: ReactNode;
  /** Narrow, centred content for forms. */
  narrow?: boolean;
  /** Shows the refresh button with the last-updated time (pages with live ledger data). */
  refreshable?: boolean;
}

/** A page: breadcrumbs, title, actions on the right, then the content. */
export function Page({ title, subtitle, breadcrumbs, actions, children, narrow = false, refreshable = false }: PageProps) {
  return (
    <main className={cn('mx-auto px-4 pb-28 pt-6 sm:px-6 lg:px-10 lg:pb-16 lg:pt-9', narrow ? 'max-w-3xl' : 'max-w-content')}>
      <header className="mb-6">
        {breadcrumbs && <Breadcrumbs items={breadcrumbs} className="mb-2" />}
        <div className="flex flex-wrap items-center justify-between gap-x-6 gap-y-3">
          <div className="min-w-0">
            <h1 className="break-words text-headline-md text-on-surface sm:text-headline-lg">{title}</h1>
            {subtitle && <div className="mt-1 text-body-md text-on-surface-variant">{subtitle}</div>}
          </div>
          {(actions || refreshable) && (
            <div className="flex flex-wrap items-center gap-2">
              {actions}
              {refreshable && <RefreshButton />}
            </div>
          )}
        </div>
      </header>
      {children}
    </main>
  );
}
