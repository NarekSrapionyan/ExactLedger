import { screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { ApiError } from '@/api/errors';
import type { TrialBalanceResponse } from '@/api/generated/model';
import { renderWithProviders } from '@/test/render';
import { LedgerKpis } from './LedgerKpis';

interface TrialQuery {
  data: TrialBalanceResponse[] | undefined;
  isPending: boolean;
  isError: boolean;
  error: unknown;
  refetch: () => void;
}

const trial = vi.hoisted((): { current: unknown } => ({ current: undefined }));

vi.mock('@/api/generated/endpoints/ledger/ledger', () => ({
  useGetV1LedgerTrialBalance: () => trial.current,
}));
vi.mock('@/api/generated/endpoints/reports/reports', () => ({
  useReadFinancialReport: () => ({ data: undefined, isPending: false, isError: true, error: new ApiError(503, 'LEDGER_BUSY', 'Busy.') }),
}));

function setTrial(query: Partial<TrialQuery>) {
  trial.current = { data: undefined, isPending: false, isError: false, error: null, refetch: vi.fn(), ...query } satisfies TrialQuery;
}

const row = (overrides: Partial<TrialBalanceResponse> = {}): TrialBalanceResponse => ({
  currency: 'USD',
  debitTotal: { amount: '120.50', currency: 'USD' },
  creditTotal: { amount: '120.50', currency: 'USD' },
  isBalanced: true,
  ...overrides,
});

function renderKpis() {
  renderWithProviders(<LedgerKpis currency="USD" accountBalances={undefined} accountBalancesPending={false} />);
}

describe('LedgerKpis trial balance', () => {
  beforeEach(() => setTrial({}));

  it('does not present a failed trial-balance read as a zero, balanced ledger', () => {
    setTrial({ isError: true, error: new ApiError(500, 'INTERNAL', 'Failed.') });
    renderKpis();

    expect(screen.getByText('Could not load')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Retry' })).toBeInTheDocument();
    expect(screen.queryByText('Debits equal credits')).not.toBeInTheDocument();
    expect(screen.queryByText(/USD\s*0\.00/)).not.toBeInTheDocument();
  });

  it('shows zero and balanced for a currency with no postings', () => {
    setTrial({ data: [] });
    renderKpis();

    expect(screen.getByText('Debits equal credits')).toBeInTheDocument();
    expect(screen.getAllByText(/USD\s*0\.00/).length).toBeGreaterThan(0);
  });

  it('flags an unbalanced ledger', () => {
    setTrial({ data: [row({ isBalanced: false, creditTotal: { amount: '120.00', currency: 'USD' } })] });
    renderKpis();

    expect(screen.getByText('Not balanced')).toBeInTheDocument();
    expect(screen.queryByText('Debits equal credits')).not.toBeInTheDocument();
  });
});
