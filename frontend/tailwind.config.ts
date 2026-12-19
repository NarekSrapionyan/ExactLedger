import type { Config } from 'tailwindcss';

// ExactLedger design tokens. The token names follow the design hand-off
// (docs/design/exactledger-web-design/shared/tailwind.config.js); the values are the refined, neutral
// palette and type scale. Colours resolve to CSS variables in src/styles/index.css, so dark mode is the
// `dark` class on <html>.
const color = (name: string) => `var(--c-${name})`;
const names = [
  'primary', 'primary-hover', 'on-primary', 'primary-container', 'on-primary-container',
  'secondary', 'on-secondary', 'secondary-container', 'on-secondary-container',
  'tertiary', 'on-tertiary', 'tertiary-container', 'on-tertiary-container',
  'success', 'on-success', 'success-container', 'on-success-container',
  'warning', 'on-warning', 'warning-container', 'on-warning-container',
  'error', 'on-error', 'error-container', 'on-error-container',
  'background', 'on-background', 'surface', 'surface-dim', 'surface-bright',
  'surface-container-lowest', 'surface-container-low', 'surface-container',
  'surface-container-high', 'surface-container-highest', 'on-surface',
  'surface-variant', 'on-surface-variant', 'outline', 'outline-variant',
  'inverse-surface', 'inverse-on-surface', 'inverse-primary', 'scrim',
] as const;

export default {
  darkMode: 'class',
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: Object.fromEntries(names.map((name) => [name, color(name)])),
      borderRadius: { sm: '4px', DEFAULT: '6px', md: '8px', lg: '12px', xl: '16px', full: '9999px' },
      spacing: {
        'gutter-xs': '4px', 'gutter-sm': '8px', 'gutter-md': '12px', 'gutter-lg': '16px',
        'gutter-xl': '24px', section: '24px', 'page-margin': '16px',
        sidebar: '232px', topbar: '56px', tabbar: '60px',
      },
      maxWidth: { content: '1200px', form: '560px' },
      fontFamily: {
        display: ['"Geist Variable"', 'system-ui', 'sans-serif'],
        headline: ['"Geist Variable"', 'system-ui', 'sans-serif'],
        title: ['"Geist Variable"', 'system-ui', 'sans-serif'],
        body: ['"Geist Variable"', 'system-ui', 'sans-serif'],
        label: ['"Geist Variable"', 'system-ui', 'sans-serif'],
        mono: ['"Geist Mono Variable"', 'ui-monospace', 'monospace'],
      },
      fontSize: {
        'display-xl': ['36px', { lineHeight: '40px', letterSpacing: '-0.9px', fontWeight: '600' }],
        'display-lg': ['30px', { lineHeight: '36px', letterSpacing: '-0.7px', fontWeight: '600' }],
        'display-lg-mobile': ['26px', { lineHeight: '32px', letterSpacing: '-0.5px', fontWeight: '600' }],
        'headline-lg': ['24px', { lineHeight: '30px', letterSpacing: '-0.5px', fontWeight: '600' }],
        'headline-md': ['20px', { lineHeight: '26px', letterSpacing: '-0.35px', fontWeight: '600' }],
        'title-lg': ['16px', { lineHeight: '22px', letterSpacing: '-0.15px', fontWeight: '600' }],
        'title-md': ['14px', { lineHeight: '20px', letterSpacing: '-0.05px', fontWeight: '600' }],
        'body-lg': ['15px', { lineHeight: '22px', letterSpacing: '0px', fontWeight: '400' }],
        'body-md': ['14px', { lineHeight: '20px', letterSpacing: '0px', fontWeight: '400' }],
        'body-sm': ['12.5px', { lineHeight: '17px', letterSpacing: '0px', fontWeight: '400' }],
        'label-lg': ['14px', { lineHeight: '20px', letterSpacing: '0px', fontWeight: '500' }],
        'label-md': ['12.5px', { lineHeight: '16px', letterSpacing: '0px', fontWeight: '500' }],
        'label-sm': ['11.5px', { lineHeight: '14px', letterSpacing: '0.1px', fontWeight: '500' }],
        'mono-md': ['12.5px', { lineHeight: '18px', letterSpacing: '0px', fontWeight: '400' }],
        'mono-sm': ['11.5px', { lineHeight: '16px', letterSpacing: '0px', fontWeight: '400' }],
      },
      boxShadow: {
        segment: '0 1px 2px var(--c-shadow)',
        card: '0 1px 2px var(--c-shadow)',
        menu: '0 4px 16px var(--c-shadow-strong)',
        dialog: '0 16px 40px var(--c-shadow-strong)',
      },
      keyframes: {
        // Winter greeting: Santa rises from the bottom edge, then sways gently.
        'santa-in': { from: { transform: 'translateY(110%)' }, to: { transform: 'translateY(0)' } },
        'santa-sway': { '0%, 100%': { transform: 'rotate(-2deg)' }, '50%': { transform: 'rotate(2deg)' } },
      },
      animation: {
        'santa-in': 'santa-in 700ms cubic-bezier(0.2, 0.9, 0.3, 1.15) both',
        'santa-sway': 'santa-sway 3.2s ease-in-out 700ms infinite',
      },
      transitionDuration: { 'state-change': '100ms', 'surface-enter': '240ms', 'surface-exit': '160ms' },
      transitionTimingFunction: {
        'state-change': 'ease-out',
        'surface-enter': 'cubic-bezier(0.2, 0, 0, 1)',
        'surface-exit': 'cubic-bezier(0.3, 0, 1, 1)',
      },
    },
  },
  plugins: [],
} satisfies Config;
