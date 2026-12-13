import { useEffect, useId, useRef, type KeyboardEvent, type ReactNode } from 'react';
import { createPortal } from 'react-dom';
import { cn } from '@/lib/cn';
import { IconButton } from './Button';

interface DialogProps {
  open: boolean;
  onClose: () => void;
  title: ReactNode;
  description?: ReactNode;
  children: ReactNode;
  footer?: ReactNode;
  /** Prevent closing (Esc, backdrop) while a request is in flight. */
  busy?: boolean;
  size?: 'md' | 'lg';
}

const FOCUSABLE = 'button:not([disabled]), [href], input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])';

/**
 * Modal dialog: centered on desktop, bottom sheet below 1024px (design rule). Esc and backdrop
 * click close it, focus moves inside and is returned to the trigger on close.
 */
export function Dialog({ open, onClose, title, description, children, footer, busy = false, size = 'md' }: DialogProps) {
  const titleId = useId();
  const panel = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return undefined;
    const previous = document.activeElement as HTMLElement | null;
    const first = panel.current?.querySelector<HTMLElement>(FOCUSABLE);
    (first ?? panel.current)?.focus();
    const overflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    return () => {
      document.body.style.overflow = overflow;
      previous?.focus();
    };
  }, [open]);

  if (!open) return null;

  const close = () => {
    if (!busy) onClose();
  };

  function onKeyDown(event: KeyboardEvent) {
    if (event.key === 'Escape') {
      event.stopPropagation();
      close();
      return;
    }
    if (event.key !== 'Tab' || !panel.current) return;
    const items = Array.from(panel.current.querySelectorAll<HTMLElement>(FOCUSABLE));
    const firstItem = items[0];
    const lastItem = items[items.length - 1];
    if (!firstItem || !lastItem) return;
    if (event.shiftKey && document.activeElement === firstItem) {
      event.preventDefault();
      lastItem.focus();
    } else if (!event.shiftKey && document.activeElement === lastItem) {
      event.preventDefault();
      firstItem.focus();
    }
  }

  return createPortal(
    <div className="fixed inset-0 z-50 flex items-end justify-center lg:items-center lg:p-6" onKeyDown={onKeyDown}>
      <div className="absolute inset-0 bg-scrim" aria-hidden="true" onClick={close} />
      <div
        ref={panel}
        role="dialog"
        aria-modal="true"
        aria-labelledby={titleId}
        tabIndex={-1}
        className={cn(
          'relative flex max-h-[92vh] w-full flex-col rounded-t-xl border border-outline-variant bg-surface-container-lowest shadow-dialog focus:outline-none lg:rounded-lg',
          size === 'lg' ? 'lg:max-w-2xl' : 'lg:max-w-lg',
        )}
      >
        <div className="mx-auto mt-2 h-1 w-10 rounded-full bg-outline-variant lg:hidden" aria-hidden="true" />
        <div className="flex items-start gap-4 px-6 pb-1 pt-5">
          <div className="min-w-0 flex-1">
            <h2 id={titleId} className="font-title text-title-lg text-on-surface">{title}</h2>
            {description && <div className="mt-1 text-body-md text-on-surface-variant">{description}</div>}
          </div>
          <IconButton icon="close" label="Close dialog" onClick={close} disabled={busy} className="-mr-2 -mt-1" />
        </div>
        <div className="overflow-y-auto px-6 py-3">{children}</div>
        {footer && (
          <div className="flex flex-col-reverse gap-2 border-t border-outline-variant bg-surface-container-low px-6 py-3.5 pb-[max(0.875rem,env(safe-area-inset-bottom))] sm:flex-row sm:justify-end lg:rounded-b-lg">
            {footer}
          </div>
        )}
      </div>
    </div>,
    document.body,
  );
}
