import { useEffect, useRef } from 'react';
import { useTheme } from '@/lib/themeContext';
import { createFlakes, flakeX, stepFlake, type Flake } from './snow';

function prefersReducedMotion(): boolean {
  return typeof window.matchMedia === 'function' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
}

/**
 * Falling snow over the whole window. It never takes clicks, and with reduced motion the flakes
 * are drawn once and stay still. The colour comes from the theme's --c-snow token.
 */
export function SnowCanvas() {
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const { theme } = useTheme();

  useEffect(() => {
    const canvas = canvasRef.current;
    const context = canvas?.getContext('2d');
    if (!canvas || !context) {
      return undefined;
    }
    const color = getComputedStyle(document.documentElement).getPropertyValue('--c-snow').trim() || 'white';
    const still = prefersReducedMotion();
    let width = 0;
    let height = 0;
    let flakes: Flake[] = [];

    const resize = () => {
      const ratio = window.devicePixelRatio || 1;
      width = window.innerWidth;
      height = window.innerHeight;
      canvas.width = Math.round(width * ratio);
      canvas.height = Math.round(height * ratio);
      context.setTransform(ratio, 0, 0, ratio, 0, 0);
      flakes = createFlakes(width, height);
    };

    const draw = () => {
      context.clearRect(0, 0, width, height);
      context.fillStyle = color;
      for (const flake of flakes) {
        context.globalAlpha = flake.opacity;
        context.beginPath();
        context.arc(flakeX(flake), flake.y, flake.r, 0, Math.PI * 2);
        context.fill();
      }
      context.globalAlpha = 1;
    };

    resize();
    draw();
    window.addEventListener('resize', resize);
    if (still) {
      const redraw = () => draw();
      window.addEventListener('resize', redraw);
      return () => {
        window.removeEventListener('resize', resize);
        window.removeEventListener('resize', redraw);
      };
    }

    let frame = 0;
    let last = performance.now();
    const tick = (now: number) => {
      // Cap the step so a tab that was in the background does not drop every flake at once.
      const seconds = Math.min((now - last) / 1000, 0.05);
      last = now;
      flakes = flakes.map((flake) => stepFlake(flake, seconds, width, height));
      draw();
      frame = requestAnimationFrame(tick);
    };
    frame = requestAnimationFrame(tick);
    return () => {
      cancelAnimationFrame(frame);
      window.removeEventListener('resize', resize);
    };
  }, [theme]);

  return <canvas ref={canvasRef} aria-hidden="true" className="pointer-events-none fixed inset-0 h-full w-full" />;
}
