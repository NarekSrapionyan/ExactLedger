import type { HTMLAttributes, ReactNode } from 'react';
import { cn } from '@/lib/cn';

/** A white card with a hairline border and a barely visible shadow. */
export function Card({ className, children, ...rest }: HTMLAttributes<HTMLElement>) {
  return (
    <section className={cn('rounded-lg border border-outline-variant bg-surface-container-lowest shadow-card', className)} {...rest}>
      {children}
    </section>
  );
}

interface CardHeaderProps {
  title: ReactNode;
  description?: ReactNode;
  eyebrow?: ReactNode;
  action?: ReactNode;
  className?: string;
}

/** Card title row: optional eyebrow, title, description and a right-aligned action. */
export function CardHeader({ title, description, eyebrow, action, className }: CardHeaderProps) {
  return (
    <div className={cn('flex items-start justify-between gap-4 px-5 py-4', className)}>
      <div className="min-w-0">
        {eyebrow && <p className="mb-0.5 text-body-sm text-on-surface-variant">{eyebrow}</p>}
        <h2 className="font-title text-title-lg text-on-surface">{title}</h2>
        {description && <p className="mt-0.5 text-body-md text-on-surface-variant">{description}</p>}
      </div>
      {action && <div className="shrink-0">{action}</div>}
    </div>
  );
}
