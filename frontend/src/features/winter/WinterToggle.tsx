import { IconButton } from '@/components/ui/Button';
import { cn } from '@/lib/cn';
import { setWinterGreeting, useWinterGreeting } from './winterState';

/** Starts or stops the winter greeting (snow and Santa). */
export function WinterToggle({ className }: { className?: string }) {
  const active = useWinterGreeting();
  return (
    <IconButton
      icon="ac_unit"
      label={active ? 'Stop the winter greeting' : 'Winter greeting'}
      aria-pressed={active}
      onClick={() => setWinterGreeting(!active)}
      className={cn(active && 'text-primary hover:text-primary', className)}
    />
  );
}
