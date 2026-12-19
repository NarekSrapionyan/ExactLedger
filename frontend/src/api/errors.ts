import axios from 'axios';

/**
 * The backend's problem document: RFC 7807 plus a stable `code`, a human `message` and a
 * `correlationId` (backend docs/development/authentication.md, "Errors"). Validation problems
 * add `errors` keyed by field. Clients branch on `code`, never on the message.
 */
export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
    readonly correlationId: string | null = null,
    readonly fieldErrors: Readonly<Record<string, readonly string[]>> = {},
    readonly retryAfterSeconds: number | null = null,
  ) {
    super(message);
    this.name = 'ApiError';
  }

  /** The first message for a field, matching keys case-insensitively ("Gross.Amount" ↔ "gross.amount"). */
  fieldMessage(field: string): string | undefined {
    const key = Object.keys(this.fieldErrors).find((name) => name.toLowerCase() === field.toLowerCase());
    return key === undefined ? undefined : this.fieldErrors[key]?.[0];
  }
}

interface ProblemBody {
  title?: unknown;
  code?: unknown;
  message?: unknown;
  detail?: unknown;
  correlationId?: unknown;
  errors?: unknown;
}

const STATUS_MESSAGES: Readonly<Record<number, string>> = {
  401: 'Your session has ended. Sign in again.',
  403: 'Your role does not allow this action.',
  404: 'The requested record was not found or is not available to you.',
  409: 'The request conflicts with the current state of the ledger.',
  429: 'Too many attempts. Wait a minute and try again.',
  503: 'The ledger is busy. Try again in a moment.',
};

function text(value: unknown): string | null {
  return typeof value === 'string' && value.trim() !== '' ? value : null;
}

function fieldErrorsOf(value: unknown): Record<string, string[]> {
  if (typeof value !== 'object' || value === null) {
    return {};
  }
  return Object.fromEntries(
    Object.entries(value).map(([key, messages]) => [key, Array.isArray(messages) ? messages.map(String) : [String(messages)]]),
  );
}

function parseBody(data: unknown): ProblemBody {
  if (typeof data === 'string') {
    try {
      return JSON.parse(data) as ProblemBody;
    } catch {
      return {};
    }
  }
  return typeof data === 'object' && data !== null ? data : {};
}

/** Converts anything thrown by axios (or a non-axios error) into an ApiError. */
export function toApiError(error: unknown): ApiError {
  if (error instanceof ApiError) {
    return error;
  }
  if (!axios.isAxiosError(error)) {
    return new ApiError(0, 'UNEXPECTED', error instanceof Error ? error.message : 'Something went wrong.');
  }
  if (!error.response) {
    return new ApiError(0, 'NETWORK_ERROR', 'The ExactLedger API could not be reached. Check that it is running.');
  }
  const { status, headers } = error.response;
  const body = parseBody(error.response.data);
  const retryAfter = Number.parseInt(String(headers['retry-after'] ?? ''), 10);
  return new ApiError(
    status,
    text(body.code) ?? `HTTP_${status}`,
    text(body.message) ?? text(body.detail) ?? text(body.title) ?? STATUS_MESSAGES[status] ?? `The request failed (HTTP ${status}).`,
    text(body.correlationId),
    fieldErrorsOf(body.errors),
    Number.isNaN(retryAfter) ? null : retryAfter,
  );
}

/** A short human message for any error, for toasts and inline error states. */
export function errorMessage(error: unknown): string {
  return toApiError(error).message;
}
