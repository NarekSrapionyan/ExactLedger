/** One snowflake on the canvas, in CSS pixels. */
export interface Flake {
  x: number;
  y: number;
  /** Radius. Larger flakes are nearer: they fall faster and are more opaque. */
  r: number;
  /** Fall speed in pixels per second. */
  speed: number;
  /** Sideways sway in pixels and its phase. */
  sway: number;
  phase: number;
  opacity: number;
}

/** About one flake per 9,000 square pixels, between 40 (phones) and 160 (large screens). */
export function flakeCount(width: number, height: number): number {
  return Math.round(Math.min(160, Math.max(40, (width * height) / 9000)));
}

/** A flake at a random position; `top` starts it just above the screen instead of anywhere on it. */
export function createFlake(width: number, height: number, random: () => number = Math.random, top = false): Flake {
  const depth = random();
  return {
    x: random() * width,
    y: top ? -10 - random() * 40 : random() * height,
    r: 1.2 + depth * 2.8,
    speed: 30 + depth * 60,
    sway: 8 + random() * 22,
    phase: random() * Math.PI * 2,
    opacity: 0.45 + depth * 0.5,
  };
}

export function createFlakes(width: number, height: number, random: () => number = Math.random): Flake[] {
  return Array.from({ length: flakeCount(width, height) }, () => createFlake(width, height, random));
}

/** Moves a flake by `seconds`; a flake that leaves the bottom starts again above the screen. */
export function stepFlake(flake: Flake, seconds: number, width: number, height: number, random: () => number = Math.random): Flake {
  const y = flake.y + flake.speed * seconds;
  if (y - flake.r > height) {
    return createFlake(width, height, random, true);
  }
  return { ...flake, y, phase: flake.phase + seconds * 0.9 };
}

/** Where the flake is drawn: its column plus the current sway. */
export function flakeX(flake: Flake): number {
  return flake.x + Math.sin(flake.phase) * flake.sway;
}
