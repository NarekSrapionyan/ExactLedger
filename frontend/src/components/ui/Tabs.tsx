import { useRef, type KeyboardEvent, type ReactNode } from 'react';
import { cn } from '@/lib/cn';

export interface TabItem<T extends string> {
  value: T;
  label: ReactNode;
}

interface TabsProps<T extends string> {
  items: readonly TabItem<T>[];
  value: T;
  onChange: (value: T) => void;
  label: string;
  className?: string;
}

/** Arrow keys move between tabs (WAI-ARIA tabs pattern). */
function useArrowKeys<T extends string>(items: readonly TabItem<T>[], value: T, onChange: (value: T) => void) {
  const refs = useRef<Array<HTMLButtonElement | null>>([]);
  return {
    refs,
    onKeyDown: (event: KeyboardEvent) => {
      const index = items.findIndex((item) => item.value === value);
      const step = event.key === 'ArrowRight' ? 1 : event.key === 'ArrowLeft' ? -1 : 0;
      if (step === 0 || index < 0) return;
      event.preventDefault();
      const next = (index + step + items.length) % items.length;
      const item = items[next];
      if (item) {
        onChange(item.value);
        refs.current[next]?.focus();
      }
    },
  };
}

/** Underlined tabs, as on Escrow and Reports. */
export function Tabs<T extends string>({ items, value, onChange, label, className }: TabsProps<T>) {
  const { refs, onKeyDown } = useArrowKeys(items, value, onChange);
  return (
    <div role="tablist" aria-label={label} onKeyDown={onKeyDown} className={cn('flex gap-6 overflow-x-auto border-b border-outline-variant', className)}>
      {items.map((item, index) => {
        const selected = item.value === value;
        return (
          <button
            key={item.value}
            ref={(element) => { refs.current[index] = element; }}
            type="button"
            role="tab"
            aria-selected={selected}
            tabIndex={selected ? 0 : -1}
            onClick={() => onChange(item.value)}
            className={cn(
              'relative -mb-px h-10 shrink-0 whitespace-nowrap border-b-2 font-label text-label-lg transition-colors duration-state-change',
              selected ? 'border-on-surface text-on-surface' : 'border-transparent text-on-surface-variant hover:text-on-surface',
            )}
          >
            {item.label}
          </button>
        );
      })}
    </div>
  );
}

/** Pill segmented control for the ledger currency (USD / JPY / KWD). `fullWidth` for phone layouts. */
export function SegmentedControl<T extends string>({ items, value, onChange, label, className, fullWidth = false }: TabsProps<T> & { fullWidth?: boolean }) {
  const { refs, onKeyDown } = useArrowKeys(items, value, onChange);
  return (
    <div
      role="tablist"
      aria-label={label}
      onKeyDown={onKeyDown}
      className={cn('rounded-md bg-surface-container p-0.5', fullWidth ? 'flex [&>button]:flex-1' : 'inline-flex', className)}
    >
      {items.map((item, index) => {
        const selected = item.value === value;
        return (
          <button
            key={item.value}
            ref={(element) => { refs.current[index] = element; }}
            type="button"
            role="tab"
            aria-selected={selected}
            tabIndex={selected ? 0 : -1}
            onClick={() => onChange(item.value)}
            className={cn(
              'h-7 min-w-[52px] rounded-[5px] px-3 font-label text-label-md transition-colors duration-state-change',
              selected ? 'bg-surface-container-lowest text-on-surface shadow-segment' : 'text-on-surface-variant hover:text-on-surface',
            )}
          >
            {item.label}
          </button>
        );
      })}
    </div>
  );
}

/** Pill filter chips (All / USD / JPY / KWD) on the Settlements list. */
export function FilterChips<T extends string>({ items, value, onChange, label, className }: TabsProps<T>) {
  return (
    <div role="group" aria-label={label} className={cn('flex flex-wrap gap-2', className)}>
      {items.map((item) => {
        const selected = item.value === value;
        return (
          <button
            key={item.value}
            type="button"
            aria-pressed={selected}
            onClick={() => onChange(item.value)}
            className={cn(
              'h-7 rounded-full border px-3 font-label text-label-md transition-colors duration-state-change',
              selected ? 'border-inverse-surface bg-inverse-surface text-inverse-on-surface' : 'border-outline-variant bg-surface-container-lowest text-on-surface-variant hover:text-on-surface',
            )}
          >
            {item.label}
          </button>
        );
      })}
    </div>
  );
}
