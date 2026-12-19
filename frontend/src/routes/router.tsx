import { createBrowserRouter, type RouteObject } from 'react-router';
import { AppLayout } from '@/components/shell/AppLayout';
import { LoginPage } from '@/features/auth/LoginPage';
import type { Permission } from '@/lib/roles';
import { HomeRoute, NoAccess, NotFound, RequireAuth, RequirePermission } from './guards';
import { RootLayout } from './RootLayout';
import { RouteFallback } from './RouteFallback';

/**
 * A page loaded on first visit (code splitting). With a `permission`, it is shown only when the
 * role grants it; without one, every signed-in identity may open it (account, help).
 */
function page(path: string, permission: Permission | null, load: () => Promise<React.ComponentType>): RouteObject {
  return {
    path,
    HydrateFallback: RouteFallback,
    lazy: async () => {
      const Component = await load();
      return {
        Component: () =>
          permission ? (
            <RequirePermission permission={permission}>
              <Component />
            </RequirePermission>
          ) : (
            <Component />
          ),
      };
    },
  };
}

export const router = createBrowserRouter([
  {
    element: <RootLayout />,
    children: [
      { path: '/login', element: <LoginPage /> },
      {
        element: (
          <RequireAuth>
            <AppLayout />
          </RequireAuth>
        ),
        children: [
          {
            index: true,
            HydrateFallback: RouteFallback,
            lazy: async () => {
              const [{ OperatorOverviewPage }, { PayeeOverviewPage }, { WorkspaceHomePage }] = await Promise.all([
                import('@/features/overview/OperatorOverviewPage'),
                import('@/features/overview/PayeeOverviewPage'),
                import('@/features/overview/WorkspaceHomePage'),
              ]);
              return { Component: () => <HomeRoute operator={<OperatorOverviewPage />} payee={<PayeeOverviewPage />} workspace={<WorkspaceHomePage />} /> };
            },
          },
          page('settlements', 'readSettlement', async () => (await import('@/features/settlements/SettlementsPage')).SettlementsPage),
          page('settlements/new', 'submitTradeOrRefund', async () => (await import('@/features/settlements/new/NewSettlementPage')).NewSettlementPage),
          page('settlements/:id', 'readSettlement', async () => (await import('@/features/settlements/detail/SettlementDetailPage')).SettlementDetailPage),
          page('settlements/:id/trace', 'readSettlement', async () => (await import('@/features/settlements/trace/TracePage')).TracePage),
          page('escrow', 'readBalancesAndPayouts', async () => (await import('@/features/escrow/EscrowPage')).EscrowPage),
          page('escrow/holds/:id', 'readBalancesAndPayouts', async () => (await import('@/features/escrow/HoldDetailPage')).HoldDetailPage),
          page('clearing', 'runClearing', async () => (await import('@/features/clearing/ClearingBatchesPage')).ClearingBatchesPage),
          page('clearing/:batchId', 'runClearing', async () => (await import('@/features/clearing/ClearingBatchPage')).ClearingBatchPage),
          page('reports', 'readBalancesAndPayouts', async () => (await import('@/features/reports/ReportsPage')).ReportsPage),
          page('statements', 'readBalancesAndPayouts', async () => (await import('@/features/reports/ReportsPage')).ReportsPage),
          page('ledger/accounts/:id', 'readLedger', async () => (await import('@/features/ledger/AccountBalancePage')).AccountBalancePage),
          page('admin', 'readConfiguration', async () => (await import('@/features/admin/AdministrationPage')).AdministrationPage),
          page('admin/participants/:id', 'readConfiguration', async () => (await import('@/features/admin/participants/ParticipantPage')).ParticipantPage),
          page('admin/profiles/new', 'manageConfiguration', async () => (await import('@/features/admin/profiles/ProfileEditorPage')).ProfileEditorPage),
          page('admin/profiles/:id', 'manageConfiguration', async () => (await import('@/features/admin/profiles/ProfileEditorPage')).ProfileEditorPage),
          page('admin/profiles/:id/view', 'readConfiguration', async () => (await import('@/features/admin/profiles/ProfileViewPage')).ProfileViewPage),
          page('admin/rules/new', 'manageConfiguration', async () => (await import('@/features/admin/rules/RuleEditorPage')).RuleEditorPage),
          page('admin/rules/:id', 'manageConfiguration', async () => (await import('@/features/admin/rules/RuleEditorPage')).RuleEditorPage),
          page('admin/rules/:id/view', 'readConfiguration', async () => (await import('@/features/admin/rules/RuleViewPage')).RuleViewPage),
          page('audit', 'readAudit', async () => (await import('@/features/audit/AuditPage')).AuditPage),
          page('account', null, async () => (await import('@/features/account/AccountPage')).AccountPage),
          page('help', null, async () => (await import('@/features/help/HelpPage')).HelpPage),
          { path: 'no-access', element: <NoAccess /> },
          { path: '*', element: <NotFound /> },
        ],
      },
    ],
  },
]);
