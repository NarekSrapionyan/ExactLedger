import { screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { renderWithProviders } from '@/test/render';
import { WinterGreeting } from './WinterGreeting';
import { WinterToggle } from './WinterToggle';
import { newYearOf, setWinterGreeting, useWinterGreeting } from './winterState';

/** The toggle and the overlay, as the app layout combines them. */
function Harness() {
  const active = useWinterGreeting();
  return (
    <>
      <WinterToggle />
      {active && <WinterGreeting />}
    </>
  );
}

beforeEach(() => {
  // jsdom has no canvas; the snow simply does not draw.
  vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockReturnValue(null);
});

afterEach(() => {
  setWinterGreeting(false);
  vi.restoreAllMocks();
});

describe('winter greeting', () => {
  it('shows Santa with the new-year sign when the button is pressed', async () => {
    renderWithProviders(<Harness />);
    const toggle = screen.getByRole('button', { name: 'Winter greeting' });
    expect(toggle).toHaveAttribute('aria-pressed', 'false');

    await userEvent.click(toggle);

    expect(screen.getByRole('img', { name: /Santa holding a sign: Happy New Year \d{4}!/ })).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Stop the winter greeting' })).toHaveAttribute('aria-pressed', 'true');
  });

  it('ends with Escape, the close button or the toggle', async () => {
    renderWithProviders(<Harness />);

    await userEvent.click(screen.getByRole('button', { name: 'Winter greeting' }));
    await userEvent.keyboard('{Escape}');
    expect(screen.queryByRole('img', { name: /Santa/ })).not.toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Winter greeting' }));
    await userEvent.click(screen.getByRole('button', { name: 'Close the winter greeting' }));
    expect(screen.queryByRole('img', { name: /Santa/ })).not.toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Winter greeting' }));
    await userEvent.click(screen.getByRole('button', { name: 'Stop the winter greeting' }));
    expect(screen.queryByRole('img', { name: /Santa/ })).not.toBeInTheDocument();
  });

  it('welcomes next year in December and the current year from January', () => {
    expect(newYearOf(new Date('2026-12-13T10:00:00Z'))).toBe(2027);
    expect(newYearOf(new Date('2027-01-02T10:00:00Z'))).toBe(2027);
    expect(newYearOf(new Date('2027-03-01T10:00:00Z'))).toBe(2027);
  });
});
