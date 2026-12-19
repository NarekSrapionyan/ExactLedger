import { forwardRef, type ButtonHTMLAttributes } from 'react';
import type { MaterialSymbol } from 'material-symbols';
import { cn } from '@/lib/cn';
import { Icon } from './Icon';
import { Spinner } from './Spinner';

type Variant = 'primary' | 'secondary' | 'outline' | 'danger' | 'ghost';
type Size = 'sm' | 'md' | 'lg';

interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: Variant;
  size?: Size;
  icon?: MaterialSymbol;
  loading?: boolean;
  /** Text shown next to the spinner while loading (defaults to the children). */
  loadingText?: string;
  fullWidth?: boolean;
}

const VARIANTS: Record<Variant, string> = {
  primary: 'bg-primary text-on-primary shadow-card hover:bg-primary-hover',
  secondary: 'bg-surface-container text-on-surface hover:bg-surface-container-high',
  outline: 'border border-outline-variant bg-surface-container-lowest text-on-surface shadow-card hover:bg-surface-container-low',
  danger: 'bg-error text-on-error shadow-card hover:opacity-90',
  ghost: 'text-on-surface-variant hover:bg-surface-container hover:text-on-surface',
};

const SIZES: Record<Size, string> = {
  sm: 'h-8 px-3 text-label-md gap-1.5',
  md: 'h-9 px-3.5 text-label-lg gap-2',
  lg: 'h-10 px-4 text-label-lg gap-2',
};

/** The design-system button. Sentence-case labels; `loading` disables it and shows a spinner. */
export const Button = forwardRef<HTMLButtonElement, ButtonProps>(function Button(
  { variant = 'primary', size = 'md', icon, loading = false, loadingText, fullWidth, className, children, disabled, type = 'button', onMouseDown, ...rest },
  ref,
) {
  // A submit button keeps the focus where it is when pressed. Otherwise pressing it blurs the
  // field being edited, that field's error message appears, the button moves down, and the
  // release lands outside it: the click (and the submit) is lost. Submitting validates every field.
  const keepFocus = type === 'submit';
  return (
    <button
      ref={ref}
      type={type}
      disabled={disabled || loading}
      aria-busy={loading || undefined}
      className={cn(
        'inline-flex select-none items-center justify-center whitespace-nowrap rounded font-label transition-colors duration-state-change',
        'disabled:cursor-not-allowed disabled:border-outline-variant disabled:bg-surface-container disabled:text-outline disabled:shadow-none',
        VARIANTS[variant],
        SIZES[size],
        fullWidth && 'w-full',
        className,
      )}
      {...rest}
      onMouseDown={(event) => {
        if (keepFocus) event.preventDefault();
        onMouseDown?.(event);
      }}
    >
      {loading ? <Spinner size={size === 'sm' ? 14 : 16} /> : icon && <Icon name={icon} size={size === 'sm' ? 16 : 18} className="-ml-0.5" />}
      <span>{loading && loadingText ? loadingText : children}</span>
    </button>
  );
});

interface IconButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  icon: MaterialSymbol;
  label: string;
  bordered?: boolean;
}

/** An icon-only button (theme toggle, close, sign out). The label is required for screen readers. */
export function IconButton({ icon, label, bordered = false, className, type = 'button', ...rest }: IconButtonProps) {
  return (
    <button
      type={type}
      aria-label={label}
      title={label}
      className={cn(
        'inline-flex h-9 w-9 shrink-0 items-center justify-center rounded text-on-surface-variant transition-colors duration-state-change',
        'hover:bg-surface-container hover:text-on-surface disabled:opacity-50',
        bordered && 'border border-outline-variant bg-surface-container-lowest shadow-card',
        className,
      )}
      {...rest}
    >
      <Icon name={icon} size={18} />
    </button>
  );
}
