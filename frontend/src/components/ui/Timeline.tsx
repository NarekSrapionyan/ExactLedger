import type { ReactNode } from 'react';
import type { MaterialSymbol } from 'material-symbols';
import { cn } from '@/lib/cn';
import { Icon } from './Icon';

export interface TimelineStep {
  title: ReactNode;
  detail?: ReactNode;
  icon: MaterialSymbol;
  state: 'done' | 'current' | 'upcoming' | 'stopped';
}

const DOT: Record<TimelineStep['state'], string> = {
  done: 'border-success bg-success text-on-success',
  current: 'border-warning bg-surface-container-lowest text-warning',
  upcoming: 'border-outline-variant bg-surface-container-lowest text-outline',
  stopped: 'border-error bg-error text-on-error',
};

/** A vertical list of lifecycle steps (escrow hold, clearing batch). */
export function Timeline({ steps }: { steps: readonly TimelineStep[] }) {
  return (
    <ol className="flex flex-col">
      {steps.map((step, index) => (
        <li key={index} className="relative flex gap-3.5 pb-5 last:pb-0">
          {index < steps.length - 1 && <span aria-hidden="true" className="absolute left-[13px] top-8 h-[calc(100%-2.25rem)] w-px bg-outline-variant" />}
          <span className={cn('flex h-7 w-7 shrink-0 items-center justify-center rounded-full border', DOT[step.state])}>
            <Icon name={step.icon} size={15} />
          </span>
          <div className="min-w-0 pt-1">
            <p className={cn('font-label text-label-lg', step.state === 'upcoming' ? 'text-on-surface-variant' : 'text-on-surface')}>{step.title}</p>
            {step.detail && <p className="mt-0.5 text-body-sm text-on-surface-variant">{step.detail}</p>}
          </div>
        </li>
      ))}
    </ol>
  );
}
