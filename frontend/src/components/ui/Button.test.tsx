import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { Button } from './Button';

describe('Button', () => {
  it('keeps the focus in the form when a submit button is pressed', () => {
    render(<Button type="submit">Save</Button>);
    // fireEvent returns false when the default action (moving the focus) was prevented.
    expect(fireEvent.mouseDown(screen.getByRole('button', { name: 'Save' }))).toBe(false);
  });

  it('leaves other buttons alone', () => {
    render(<Button>Cancel</Button>);
    expect(fireEvent.mouseDown(screen.getByRole('button', { name: 'Cancel' }))).toBe(true);
  });
});
