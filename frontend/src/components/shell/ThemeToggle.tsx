import { useTheme } from '@/lib/themeContext';
import { IconButton } from '../ui/Button';

/** Switches between the light and dark theme. */
export function ThemeToggle({ className }: { className?: string }) {
  const { theme, toggleTheme } = useTheme();
  const label = theme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode';
  return <IconButton icon={theme === 'dark' ? 'light_mode' : 'dark_mode'} label={label} onClick={toggleTheme} className={className} />;
}
