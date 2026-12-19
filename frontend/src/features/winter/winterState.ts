import { useSyncExternalStore } from 'react';

/**
 * Whether the winter greeting is showing. Shared by the toggle buttons (sidebar and phone top bar)
 * and the overlay in the app layout. It is not stored: every visit starts without it.
 */
let active = false;
const listeners = new Set<() => void>();

export function setWinterGreeting(next: boolean): void {
  if (next !== active) {
    active = next;
    listeners.forEach((listener) => listener());
  }
}

function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function useWinterGreeting(): boolean {
  return useSyncExternalStore(subscribe, () => active);
}

/** The year being welcomed: next year in December, the current one in January and later. */
export function newYearOf(date: Date): number {
  return date.getUTCMonth() === 11 ? date.getUTCFullYear() + 1 : date.getUTCFullYear();
}
