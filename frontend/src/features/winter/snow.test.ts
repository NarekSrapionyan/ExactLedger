import { describe, expect, it } from 'vitest';
import { createFlake, createFlakes, flakeCount, stepFlake } from './snow';

/** A repeatable random source for the tests. */
function sequence(...values: number[]): () => number {
  let index = 0;
  return () => values[index++ % values.length] ?? 0;
}

describe('snow', () => {
  it('scales the number of flakes with the screen, within bounds', () => {
    expect(flakeCount(390, 844)).toBe(40);
    expect(flakeCount(1440, 900)).toBe(144);
    expect(flakeCount(3840, 2160)).toBe(160);
  });

  it('starts the flakes anywhere on the screen', () => {
    const flakes = createFlakes(1000, 800, sequence(0.1, 0.5, 0.9));
    expect(flakes).toHaveLength(flakeCount(1000, 800));
    for (const flake of flakes) {
      expect(flake.x).toBeGreaterThanOrEqual(0);
      expect(flake.x).toBeLessThanOrEqual(1000);
      expect(flake.y).toBeGreaterThanOrEqual(0);
      expect(flake.y).toBeLessThanOrEqual(800);
    }
  });

  it('lets a flake fall and sway', () => {
    const flake = createFlake(1000, 800, sequence(0.5));
    const next = stepFlake(flake, 0.5, 1000, 800);
    expect(next.y).toBeCloseTo(flake.y + flake.speed * 0.5);
    expect(next.phase).toBeGreaterThan(flake.phase);
  });

  it('starts a flake again above the screen once it has left the bottom', () => {
    const flake = { ...createFlake(1000, 800, sequence(0.5)), y: 805 };
    const next = stepFlake(flake, 1, 1000, 800, sequence(0.5));
    expect(next.y).toBeLessThan(0);
  });
});
