import { createContext, useContext } from 'react';

export type ToastTone = 'success' | 'error' | 'info';

export interface ToastContextValue {
  notify: (tone: ToastTone, title: string, description?: string) => void;
}

export const ToastContext = createContext<ToastContextValue | null>(null);

/** Shows a short notification (aria-live) for a completed action or a failure. */
export function useToast(): ToastContextValue {
  const context = useContext(ToastContext);
  if (!context) {
    throw new Error('useToast must be used inside ToastProvider.');
  }
  return context;
}
