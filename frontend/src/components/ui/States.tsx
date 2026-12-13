import type { ReactNode } from 'react';
import type { MaterialSymbol } from 'material-symbols';
import { ApiError, toApiError } from '@/api/errors';
import { cn } from '@/lib/cn';
import { Button } from './Button';
import { Icon } from './Icon';

interface EmptyStateProps {
  icon?: MaterialSymbol;
  title: string;
  description?: ReactNode;
  action?: ReactNode;
  className?: string;
}

/** Shown when a list or report has no rows. */
export function EmptyState({ icon = 'inbox', title, description, action, className }: EmptyStateProps) {
  return (
    <div className={cn('flex flex-col items-center px-6 py-12 text-center', className)}>
      <span className="flex h-10 w-10 items-center justify-center rounded-lg border border-outline-variant bg-surface-container-lowest text-on-surface-variant shadow-card">
        <Icon name={icon} size={20} />
      </span>
      <p className="mt-4 font-title text-title-md text-on-surface">{title}</p>
      {description && <p className="mt-1 max-w-md text-body-md text-on-surface-variant">{description}</p>}
      {action && <div className="mt-5">{action}</div>}
    </div>
  );
}

/** Shown when a request failed. Displays the API's message and correlation ID for support. */
export function ErrorState({ error, onRetry, className }: { error: unknown; onRetry?: () => void; className?: string }) {
  const problem: ApiError = toApiError(error);
  const forbidden = problem.status === 403;
  return (
    <div role="alert" className={cn('flex flex-col items-center px-6 py-12 text-center', className)}>
      <span className="flex h-10 w-10 items-center justify-center rounded-lg bg-error-container text-on-error-container">
        <Icon name={forbidden ? 'block' : 'error'} size={20} />
      </span>
      <p className="mt-4 font-title text-title-md text-on-surface">{forbidden ? 'Not available for your role' : 'This could not be loaded'}</p>
      <p className="mt-1 max-w-md text-body-md text-on-surface-variant">{problem.message}</p>
      {problem.correlationId && (
        <p className="mt-2 font-mono text-mono-sm text-on-surface-variant">Reference {problem.correlationId}</p>
      )}
      {onRetry && !forbidden && (
        <Button variant="outline" icon="refresh" className="mt-5" onClick={onRetry}>
          Try again
        </Button>
      )}
    </div>
  );
}

/** An inline error banner for failed actions inside forms and dialogs. */
export function InlineError({ error }: { error: unknown }) {
  if (!error) {
    return null;
  }
  const problem = toApiError(error);
  return (
    <div role="alert" className="flex items-start gap-2 rounded-md bg-error-container px-3 py-2.5 text-body-md text-on-error-container">
      <Icon name="error" size={18} className="mt-0.5" />
      <div className="min-w-0">
        <p>{problem.message}</p>
        {problem.code && !problem.code.startsWith('HTTP_') && (
          <p className="mt-0.5 font-mono text-mono-sm opacity-80">{problem.code}</p>
        )}
      </div>
    </div>
  );
}
