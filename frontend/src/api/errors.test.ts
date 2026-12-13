import { AxiosError, AxiosHeaders, type AxiosResponse } from 'axios';
import { describe, expect, it } from 'vitest';
import { ApiError, toApiError } from './errors';

function axiosError(status: number, data: unknown, headers: Record<string, string> = {}): AxiosError {
  const config = { headers: new AxiosHeaders() };
  const response: AxiosResponse = { status, statusText: '', data, headers, config };
  return new AxiosError('Request failed', 'ERR_BAD_RESPONSE', config, null, response);
}

describe('toApiError', () => {
  it('reads the backend problem document: code, message, correlation ID and field errors', () => {
    const error = toApiError(
      axiosError(400, {
        title: 'Bad Request',
        status: 400,
        code: 'INVALID_REQUEST',
        message: 'The request is invalid.',
        correlationId: 'abc123',
        errors: { 'Gross.Amount': ['money.amount_missing_precision'] },
      }),
    );
    expect(error).toBeInstanceOf(ApiError);
    expect(error.status).toBe(400);
    expect(error.code).toBe('INVALID_REQUEST');
    expect(error.message).toBe('The request is invalid.');
    expect(error.correlationId).toBe('abc123');
    expect(error.fieldMessage('gross.amount')).toBe('money.amount_missing_precision');
  });

  it('keeps the Retry-After of a busy ledger', () => {
    const error = toApiError(axiosError(503, { code: 'LEDGER_BUSY', message: 'Busy' }, { 'retry-after': '1' }));
    expect(error.code).toBe('LEDGER_BUSY');
    expect(error.retryAfterSeconds).toBe(1);
  });

  it('parses problem JSON returned to a text request', () => {
    const error = toApiError(axiosError(409, JSON.stringify({ code: 'BATCH_NOT_EXPORTED', message: 'Export first.' })));
    expect(error.code).toBe('BATCH_NOT_EXPORTED');
  });

  it('falls back to a status message and reports unreachable servers', () => {
    expect(toApiError(axiosError(403, '')).message).toBe('Your role does not allow this action.');
    const network = toApiError(new AxiosError('Network Error', 'ERR_NETWORK', { headers: new AxiosHeaders() }));
    expect(network.code).toBe('NETWORK_ERROR');
  });
});
