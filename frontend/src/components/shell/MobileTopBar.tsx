import { Link } from 'react-router';
import { LogoMark } from './Logo';
import { WinterToggle } from '@/features/winter/WinterToggle';
import { ThemeToggle } from './ThemeToggle';

/** The slim bar above the page on phones and tablets (<1024px): logo, winter greeting and theme. */
export function MobileTopBar() {
  return (
    <div className="sticky top-0 z-20 border-b border-outline-variant bg-background pt-[env(safe-area-inset-top)] lg:hidden">
      <div className="flex h-12 items-center gap-2 px-4 sm:px-6">
        <Link to="/" aria-label="ExactLedger home" className="flex items-center gap-2 rounded">
          <LogoMark className="h-[22px] w-[22px]" />
          <span className="text-[14px] font-semibold tracking-[-0.2px] text-on-surface">ExactLedger</span>
        </Link>
        <WinterToggle className="ml-auto" />
        <ThemeToggle className="-mr-2" />
      </div>
    </div>
  );
}
