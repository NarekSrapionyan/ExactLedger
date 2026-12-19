/**
 * The signed-in session: the bearer token, its expiry and the identity it belongs to.
 * Kept in sessionStorage so it ends with the browser tab; the backend has no refresh tokens,
 * so a session lasts at most the token's 30-minute lifetime.
 */

export interface SessionIdentity {
  id: string;
  username: string;
  roles: string[];
  clientId: string | null;
  partyId: string | null;
}

export interface Session {
  token: string;
  expiresAtUtc: string;
  identity: SessionIdentity;
}

export type SessionEndReason = 'signed-out' | 'expired';

const STORAGE_KEY = 'exactledger-session';
const listeners = new Set<(reason: SessionEndReason) => void>();
let current: Session | null = load();
let lastEndReason: SessionEndReason | null = null;

function load(): Session | null {
  try {
    const raw = sessionStorage.getItem(STORAGE_KEY);
    if (!raw) {
      return null;
    }
    const parsed = JSON.parse(raw) as Session;
    return isExpired(parsed) ? null : parsed;
  } catch {
    return null;
  }
}

export function isExpired(session: Session, now: number = Date.now()): boolean {
  const expiry = Date.parse(session.expiresAtUtc);
  return Number.isNaN(expiry) || expiry <= now;
}

export function getSession(): Session | null {
  if (current && isExpired(current)) {
    endSession('expired');
  }
  return current;
}

export function startSession(session: Session): void {
  current = session;
  lastEndReason = null;
  try {
    sessionStorage.setItem(STORAGE_KEY, JSON.stringify(session));
  } catch {
    // Storage can be unavailable (private mode); the session then lives in memory only.
  }
}

/** Ends the session and tells subscribers; the route guard then redirects to sign-in. */
export function endSession(reason: SessionEndReason): void {
  const hadSession = current !== null;
  current = null;
  if (hadSession) {
    lastEndReason = reason;
  }
  try {
    sessionStorage.removeItem(STORAGE_KEY);
  } catch {
    // Nothing to clear.
  }
  if (hadSession) {
    listeners.forEach((listener) => listener(reason));
  }
}

/** Why the last session of this tab ended (null before any, and again after a new sign-in). */
export function sessionEndReason(): SessionEndReason | null {
  return lastEndReason;
}

export function onSessionEnd(listener: (reason: SessionEndReason) => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}
