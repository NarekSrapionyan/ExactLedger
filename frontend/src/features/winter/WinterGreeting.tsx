import { useEffect, useState } from 'react';
import { IconButton } from '@/components/ui/Button';
import { Santa } from './Santa';
import { SnowCanvas } from './SnowCanvas';
import { newYearOf, setWinterGreeting } from './winterState';

/**
 * The winter greeting: snow over the page and Santa with a "Happy New Year" sign in the corner.
 * The page stays usable underneath; Escape, the close button or the toggle ends it.
 */
export function WinterGreeting() {
  const [year] = useState(() => newYearOf(new Date()));

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') setWinterGreeting(false);
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, []);

  return (
    <div className="pointer-events-none fixed inset-0 z-40 overflow-hidden">
      <SnowCanvas />
      {/* Above the bottom tab bar on phones; in the corner on desktop. */}
      <div className="absolute bottom-[calc(theme(spacing.tabbar)+env(safe-area-inset-bottom))] right-3 w-[168px] animate-santa-in sm:right-6 sm:w-[200px] lg:bottom-0 lg:right-8 lg:w-[220px]">
        <div className="pointer-events-auto relative origin-bottom animate-santa-sway">
          <Santa year={year} className="block h-auto w-full drop-shadow-[0_6px_10px_var(--c-shadow-strong)]" />
        </div>
        {/* Outside the swaying part, so the close button holds still and is easy to hit. */}
        <IconButton
          icon="close"
          label="Close the winter greeting"
          bordered
          onClick={() => setWinterGreeting(false)}
          className="pointer-events-auto absolute -left-2 top-6 h-8 w-8 rounded-full"
        />
      </div>
      <p role="status" className="sr-only">Happy New Year {year}!</p>
    </div>
  );
}
