import type { MaterialSymbol } from 'material-symbols';
import { cn } from '@/lib/cn';

interface IconProps {
  name: MaterialSymbol;
  /** Pixel size; the designs use 18, 20 and 24. */
  size?: number;
  filled?: boolean;
  className?: string;
  label?: string;
}

/** A Material Symbols Outlined icon. Decorative unless a label is given. */
export function Icon({ name, size = 20, filled = false, className, label }: IconProps) {
  return (
    <span
      className={cn('material-symbols-outlined inline-block shrink-0', filled && 'icon-fill', className)}
      style={{ fontSize: size }}
      aria-hidden={label ? undefined : true}
      aria-label={label}
      role={label ? 'img' : undefined}
    >
      {name}
    </span>
  );
}
