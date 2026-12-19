import type { ClearingBatchResponse } from '@/api/generated/model';
import { cn } from '@/lib/cn';
import { formatDateTime, plural } from '@/lib/format';
import { Icon } from '@/components/ui/Icon';

interface Step {
  title: string;
  detail: string;
  done: boolean;
  current: boolean;
}

function stepsOf(batch: ClearingBatchResponse): Step[] {
  const exported = batch.export !== null;
  const confirmed = batch.confirmation !== null;
  return [
    { title: '1. Prepare', detail: `Reserved · ${formatDateTime(batch.cutAtUtc)}`, done: true, current: false },
    {
      title: '2. Export CSV',
      detail: batch.export ? `File ready · ${plural(batch.export.recordCount, 'record')}` : 'Not exported',
      done: exported,
      current: !exported,
    },
    {
      title: '3. Confirm',
      detail: batch.confirmation ? `Confirmed · ${formatDateTime(batch.confirmation.confirmedAtUtc)}` : 'Awaiting',
      done: confirmed,
      current: exported && !confirmed,
    },
  ];
}

/** Prepare → Export CSV → Confirm progress (design 06). */
export function BatchStepper({ batch }: { batch: ClearingBatchResponse }) {
  const steps = stepsOf(batch);
  return (
    <ol className="mt-6 flex flex-col gap-4 border-t border-outline-variant pt-5 sm:flex-row sm:items-center sm:gap-0">
      {steps.map((step, index) => (
        <li key={step.title} className={cn('flex items-center gap-3', index < steps.length - 1 && 'sm:flex-1')}>
          <span
            className={cn(
              'flex h-8 w-8 shrink-0 items-center justify-center rounded-full font-label text-label-lg',
              step.done ? 'bg-success text-on-success' : step.current ? 'border-2 border-warning text-warning' : 'border-2 border-outline-variant text-on-surface-variant',
            )}
          >
            {step.done ? <Icon name="check" size={18} /> : index + 1}
          </span>
          <span className="min-w-0">
            <span className={cn('block font-label text-label-lg', step.current ? 'text-warning' : 'text-on-surface')}>{step.title}</span>
            <span className="block text-body-md text-on-surface-variant tnum">{step.detail}</span>
          </span>
          {index < steps.length - 1 && <span aria-hidden="true" className="mx-4 hidden h-px flex-1 bg-outline-variant sm:block" />}
        </li>
      ))}
    </ol>
  );
}
