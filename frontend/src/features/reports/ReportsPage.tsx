import { useState } from 'react';
import { useSearchParams } from 'react-router';
import { useReadFinancialReport } from '@/api/generated/endpoints/reports/reports';
import { Page } from '@/components/shell/Page';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Pagination } from '@/components/ui/Pagination';
import { KpiSkeleton, TableSkeleton } from '@/components/ui/Skeleton';
import { EmptyState, ErrorState } from '@/components/ui/States';
import { Tabs } from '@/components/ui/Tabs';
import { useIdentity, usePermission } from '@/features/auth/authContext';
import { GUID_PATTERN } from '@/lib/ids';
import { isCurrency } from '@/lib/money';
import { isPayeeOnly, reportKindsFor, type ReportKind } from '@/lib/roles';
import { AccountRegisterPanel } from './AccountRegisterPanel';
import { ExportReportDialog } from './ExportReportDialog';
import { ReportFilters, type FilterState } from './ReportFilters';
import { isValidPeriod, type RegisterFilter } from './registerFilter';
import { REPORT_KINDS } from './reportKinds';
import { ReportTable } from './ReportTable';
import { ReportTotals } from './ReportTotals';

const PAGE_SIZE = 50;
const REGISTER = 'account-register';
/** A report tab: a financial report kind, or the account register (a ledger read, not a report). */
type ReportTab = ReportKind | typeof REGISTER;
const REGISTER_INFO = {
  label: 'Account register',
  description: 'Opening balance, debits, credits and closing balance per ledger account for a UTC period of posting dates. Without dates it covers all activity.',
};

/** Filters sent to the API; every key is optional and never null. */
type ReportQuery = { currency?: string; partyId?: string; from?: string; to?: string; batchId?: string };

/** Builds the API filter for a kind from the UI state, sending only filters the kind accepts. */
function filterFor(kind: ReportKind, state: FilterState, payee: boolean): ReportQuery {
  const info = REPORT_KINDS[kind];
  return {
    ...(state.currency ? { currency: state.currency } : {}),
    ...(info.period && state.from ? { from: state.from } : {}),
    ...(info.period && state.to ? { to: state.to } : {}),
    ...(info.batch && GUID_PATTERN.test(state.batchId) ? { batchId: state.batchId } : {}),
    // A payee's own party is applied by the server; operators choose one.
    ...(!payee && info.party !== 'none' && GUID_PATTERN.test(state.partyId) ? { partyId: state.partyId } : {}),
  };
}

/** Reports (design 07) and the payee's Statements. Tabs follow the identity's report grants. */
export function ReportsPage() {
  const identity = useIdentity();
  const payee = isPayeeOnly(identity.roles);
  const kinds = reportKindsFor(identity.roles);
  const canReadLedger = usePermission('readLedger');
  // The register sits next to the current account balances.
  const tabs: ReportTab[] = kinds.flatMap((value): ReportTab[] => (value === 'account-balances' && canReadLedger ? [value, REGISTER] : [value]));
  const [params, setParams] = useSearchParams();
  const requested = params.get('type') as ReportTab | null;
  const tab: ReportTab = requested && tabs.includes(requested) ? requested : (payee ? 'payee-statement' : (kinds[0] ?? 'account-balances'));
  const register = tab === REGISTER;
  const kind: ReportKind = register ? 'account-balances' : tab;
  // Links from other pages (a participant, an account, a batch) open the report already filtered.
  const [filters, setFilters] = useState<FilterState>(() => ({
    currency: isCurrency(params.get('currency') ?? '') ? (params.get('currency') ?? 'USD') : 'USD',
    from: '',
    to: '',
    batchId: GUID_PATTERN.test(params.get('batchId') ?? '') ? (params.get('batchId') ?? '') : '',
    partyId: GUID_PATTERN.test(params.get('partyId') ?? '') ? (params.get('partyId') ?? '') : '',
  }));
  const [registerFilter, setRegisterFilter] = useState<RegisterFilter>(() => ({ currency: filters.currency, from: '', to: '' }));
  const [offset, setOffset] = useState(0);
  const [exportOpen, setExportOpen] = useState(false);
  const filter = filterFor(kind, filters, payee);
  const registerQuery: ReportQuery = {
    ...(registerFilter.currency ? { currency: registerFilter.currency } : {}),
    ...(registerFilter.from ? { from: registerFilter.from } : {}),
    ...(registerFilter.to ? { to: registerFilter.to } : {}),
  };
  const needsParty = !payee && REPORT_KINDS[kind].party === 'required' && !GUID_PATTERN.test(filters.partyId);
  const report = useReadFinancialReport(kind, { ...filter, offset, limit: PAGE_SIZE }, { query: { enabled: !needsParty && !register } });
  const canExport = register ? isValidPeriod(registerFilter) : !needsParty && Boolean(report.data);

  const changeKind = (next: ReportTab) => {
    setOffset(0);
    setParams({ type: next });
  };
  const changeFilters = (next: FilterState) => {
    setOffset(0);
    setFilters(next);
  };
  const total = report.data ? Number(report.data.recordCount) : 0;

  return (
    <Page
      title={payee ? 'Statements' : 'Reports'}
      refreshable
      actions={<Button icon="download" disabled={!canExport} onClick={() => setExportOpen(true)}>Export CSV</Button>}
    >
      <Tabs
        label="Report"
        items={tabs.map((value) => ({ value, label: value === REGISTER ? REGISTER_INFO.label : REPORT_KINDS[value].label }))}
        value={tab}
        onChange={changeKind}
        className="mb-5"
      />
      <p className="mb-4 text-body-md text-on-surface-variant">{register ? REGISTER_INFO.description : REPORT_KINDS[kind].description}</p>
      {register ? (
        <AccountRegisterPanel value={registerFilter} onChange={setRegisterFilter} />
      ) : (
        <>
          <ReportFilters kind={kind} payee={payee} value={filters} onChange={changeFilters} />
          {needsParty ? (
            <Card><EmptyState icon="person_search" title="Choose a payee" description="Enter the payee's party ID to read their statement." /></Card>
          ) : report.isPending ? (
            <div className="flex flex-col gap-5"><KpiSkeleton /><Card><TableSkeleton /></Card></div>
          ) : report.isError ? (
            <Card><ErrorState error={report.error} onRetry={() => void report.refetch()} /></Card>
          ) : (
            <div className="flex flex-col gap-5">
              <ReportTotals report={report.data} kind={kind} />
              <Card className="overflow-hidden">
                <h2 className="px-5 py-4 font-title text-title-lg text-on-surface">{kind === 'trial-balance' ? 'Balances by currency' : 'Rows'}</h2>
                {report.data.rows.length === 0 ? (
                  <EmptyState icon="summarize" title="No rows for these filters" description="Change the currency or period to see more." />
                ) : (
                  <>
                    <ReportTable columns={report.data.columns} rows={report.data.rows} />
                    <Pagination
                      summary={`Showing ${offset + 1}–${offset + report.data.rows.length} of ${total} rows`}
                      hasPrevious={offset > 0}
                      hasNext={offset + PAGE_SIZE < total}
                      onPrevious={() => setOffset(Math.max(0, offset - PAGE_SIZE))}
                      onNext={() => setOffset(offset + PAGE_SIZE)}
                      loading={report.isFetching}
                    />
                  </>
                )}
              </Card>
            </div>
          )}
        </>
      )}
      <ExportReportDialog open={exportOpen} onClose={() => setExportOpen(false)} kind={register ? REGISTER : kind} filter={register ? registerQuery : filter} />
    </Page>
  );
}
