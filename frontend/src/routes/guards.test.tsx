import { screen } from '@testing-library/react';
import { Route, Routes } from 'react-router';
import { afterEach, describe, expect, it } from 'vitest';
import { LoginPage } from '@/features/auth/LoginPage';
import { endSession, startSession } from '@/lib/session';
import { renderWithProviders, sessionFor } from '@/test/render';
import { RequireAuth } from './guards';

function App() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route path="/settlements" element={<RequireAuth><p>Settlements</p></RequireAuth>} />
    </Routes>
  );
}

describe('RequireAuth', () => {
  afterEach(() => {
    startSession(sessionFor(['FinanceOperator']));
    endSession('signed-out');
  });

  it('sends an expired session to sign-in with the expiry explained', async () => {
    startSession(sessionFor(['FinanceOperator']));
    endSession('expired');

    renderWithProviders(<App />, { route: '/settlements' });

    expect(await screen.findByText('Session expired')).toBeInTheDocument();
    expect(screen.queryByText('Settlements')).not.toBeInTheDocument();
  });

  it('shows no expiry message after signing out', async () => {
    startSession(sessionFor(['FinanceOperator']));
    endSession('signed-out');

    renderWithProviders(<App />, { route: '/settlements' });

    expect(await screen.findByRole('heading', { name: 'Sign in to ExactLedger' })).toBeInTheDocument();
    expect(screen.queryByText('Session expired')).not.toBeInTheDocument();
  });
});
