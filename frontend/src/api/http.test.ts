import { AxiosError, AxiosHeaders, type InternalAxiosRequestConfig } from 'axios';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { endSession, getSession, onSessionEnd, startSession, type Session } from '@/lib/session';
import { ApiError } from './errors';
import { http } from './http';

function session(token: string, username: string): Session {
  return {
    token,
    expiresAtUtc: '2099-01-01T00:00:00Z',
    identity: { id: `${username}-id`, username, roles: ['FinanceOperator'], clientId: null, partyId: null },
  };
}

/**
 * An adapter that answers 401 once `release` is called, like a slow request rejected by the API.
 * `sent` resolves when the request has left with its headers.
 */
function delayedUnauthorized() {
  let release: () => void = () => undefined;
  let markSent: () => void = () => undefined;
  const gate = new Promise<void>((resolve) => {
    release = resolve;
  });
  const sent = new Promise<void>((resolve) => {
    markSent = resolve;
  });
  const adapter = async (config: InternalAxiosRequestConfig) => {
    markSent();
    await gate;
    const response = { status: 401, statusText: 'Unauthorized', data: { code: 'UNAUTHENTICATED' }, headers: new AxiosHeaders(), config };
    throw new AxiosError('Unauthorized', AxiosError.ERR_BAD_REQUEST, config, null, response);
  };
  return { adapter, sent, release: () => release() };
}

afterEach(() => {
  endSession('signed-out');
});

describe('401 handling', () => {
  it('ends the session whose token the API rejected', async () => {
    startSession(session('token-a', 'finance'));
    const ended = vi.fn();
    const unsubscribe = onSessionEnd(ended);
    const { adapter, release } = delayedUnauthorized();

    const request = http.get('/v1/escrow', { adapter });
    release();

    await expect(request).rejects.toBeInstanceOf(ApiError);
    expect(getSession()).toBeNull();
    expect(ended).toHaveBeenCalledWith('expired');
    unsubscribe();
  });

  it('keeps a newer session when a request of the previous session is rejected late', async () => {
    startSession(session('token-a', 'finance'));
    const { adapter, sent, release } = delayedUnauthorized();
    const request = http.get('/v1/escrow', { adapter });
    await sent;

    // The user signs out and another account signs in before the old request is answered.
    endSession('signed-out');
    startSession(session('token-b', 'auditor'));
    const ended = vi.fn();
    const unsubscribe = onSessionEnd(ended);
    release();

    await expect(request).rejects.toMatchObject({ status: 401 });
    expect(getSession()?.identity.username).toBe('auditor');
    expect(ended).not.toHaveBeenCalled();
    unsubscribe();
  });

  it('leaves the session alone when a sign-in attempt is rejected', async () => {
    startSession(session('token-a', 'finance'));
    const { adapter, release } = delayedUnauthorized();
    const request = http.post('/v1/auth/login', { username: 'x', password: 'y' }, { adapter });
    release();

    await expect(request).rejects.toMatchObject({ status: 401 });
    expect(getSession()?.identity.username).toBe('finance');
  });
});
