import { useCallback, useMemo, useState, type ReactNode } from 'react';
import { cn } from '@/lib/cn';
import { Icon } from './Icon';
import { ToastContext, type ToastTone } from './toastContext';

interface ToastItem {
  id: number;
  tone: ToastTone;
  title: string;
  description?: string | undefined;
}

const TONES: Record<ToastTone, { icon: 'check_circle' | 'error' | 'info'; className: string }> = {
  success: { icon: 'check_circle', className: 'text-success' },
  error: { icon: 'error', className: 'text-error' },
  info: { icon: 'info', className: 'text-primary' },
};
let nextId = 1;

/** Short, polite notifications for completed actions and failures (aria-live). */
export function ToastProvider({ children }: { children: ReactNode }) {
  const [items, setItems] = useState<ToastItem[]>([]);

  const dismiss = useCallback((id: number) => setItems((list) => list.filter((item) => item.id !== id)), []);
  const notify = useCallback(
    (tone: ToastTone, title: string, description?: string) => {
      const id = nextId++;
      setItems((list) => [...list.slice(-3), { id, tone, title, description }]);
      window.setTimeout(() => dismiss(id), tone === 'error' ? 8000 : 5000);
    },
    [dismiss],
  );

  const value = useMemo(() => ({ notify }), [notify]);
  return (
    <ToastContext.Provider value={value}>
      {children}
      <div
        aria-live="polite"
        className="pointer-events-none fixed inset-x-0 bottom-20 z-[60] flex flex-col items-center gap-2 px-4 lg:bottom-6 lg:items-end lg:px-6"
      >
        {items.map((item) => (
          <div
            key={item.id}
            role={item.tone === 'error' ? 'alert' : 'status'}
            className="pointer-events-auto flex w-full max-w-sm items-start gap-3 rounded-lg border border-outline-variant bg-surface-container-lowest px-4 py-3 shadow-menu"
          >
            <Icon name={TONES[item.tone].icon} size={18} className={cn('mt-px', TONES[item.tone].className)} />
            <div className="min-w-0 flex-1">
              <p className="font-label text-label-lg text-on-surface">{item.title}</p>
              {item.description && <p className="mt-0.5 text-body-md text-on-surface-variant">{item.description}</p>}
            </div>
            <button
              type="button"
              onClick={() => dismiss(item.id)}
              aria-label="Dismiss notification"
              className="rounded text-on-surface-variant hover:text-on-surface"
            >
              <Icon name="close" size={18} />
            </button>
          </div>
        ))}
      </div>
    </ToastContext.Provider>
  );
}
