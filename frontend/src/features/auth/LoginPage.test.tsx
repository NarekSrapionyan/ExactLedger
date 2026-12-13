import { screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it, vi } from 'vitest';
import { ApiError } from '@/api/errors';
import { renderWithProviders } from '@/test/render';
import { LoginPage } from './LoginPage';

describe('LoginPage', () => {
  it('validates required fields before calling the API', async () => {
    const signIn = vi.fn(() => Promise.resolve());
    renderWithProviders(<LoginPage />, { auth: { signIn }, route: '/login' });

    await userEvent.click(screen.getByRole('button', { name: 'Sign in' }));

    expect(await screen.findByText('Enter your username.')).toBeInTheDocument();
    expect(screen.getByText('Enter your password.')).toBeInTheDocument();
    expect(signIn).not.toHaveBeenCalled();
  });

  it('shows "Invalid credentials" when the API answers 401', async () => {
    const signIn = vi.fn(() => Promise.reject(new ApiError(401, 'INVALID_CREDENTIALS', 'Invalid credentials.')));
    renderWithProviders(<LoginPage />, { auth: { signIn }, route: '/login' });

    await userEvent.type(screen.getByLabelText('Username'), 'finance');
    await userEvent.type(screen.getByLabelText('Password'), 'wrong-password');
    await userEvent.click(screen.getByRole('button', { name: 'Sign in' }));

    expect(await screen.findByText('Invalid credentials')).toBeInTheDocument();
    expect(signIn).toHaveBeenCalledWith('finance', 'wrong-password');
  });

  it('explains the rate limit on 429', async () => {
    const signIn = vi.fn(() => Promise.reject(new ApiError(429, 'RATE_LIMITED', 'Too many attempts.')));
    renderWithProviders(<LoginPage />, { auth: { signIn }, route: '/login' });

    await userEvent.type(screen.getByLabelText('Username'), 'finance');
    await userEvent.type(screen.getByLabelText('Password'), 'secret');
    await userEvent.click(screen.getByRole('button', { name: 'Sign in' }));

    expect(await screen.findByText('Too many attempts')).toBeInTheDocument();
  });

  it('toggles password visibility', async () => {
    renderWithProviders(<LoginPage />, { route: '/login' });
    const password = screen.getByLabelText('Password');
    expect(password).toHaveAttribute('type', 'password');
    await userEvent.click(screen.getByRole('button', { name: 'Show password' }));
    expect(password).toHaveAttribute('type', 'text');
  });
});
