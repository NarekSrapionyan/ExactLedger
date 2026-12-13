/** Client-generated identifiers. */

/** A new random GUID (party IDs, stable profile/rule IDs). */
export function newGuid(): string {
  return crypto.randomUUID();
}

/**
 * An Idempotency-Key for one user command. Generate it once when the command starts and reuse
 * it for retries of the same input; the backend returns the original result for a safe retry.
 */
export function newIdempotencyKey(prefix: string): string {
  return `${prefix}-${crypto.randomUUID()}`;
}

export const GUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
