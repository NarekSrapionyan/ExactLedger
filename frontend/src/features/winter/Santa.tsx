import type { CSSProperties } from 'react';

/** Fill from a winter colour token (src/styles/index.css), so the drawing follows the theme. */
const paint = (token: string): CSSProperties => ({ fill: `var(--c-${token})` });

/** Santa holding a "Happy New Year" sign. Drawn for this app; no external artwork. */
export function Santa({ year, className }: { year: number; className?: string }) {
  return (
    <svg viewBox="0 0 240 262" className={className} role="img" aria-label={`Santa holding a sign: Happy New Year ${year}!`}>
      {/* Body and coat trim */}
      <path d="M38 262 C38 204 74 170 120 170 C166 170 202 204 202 262 Z" style={paint('winter-red')} />
      <rect x="112" y="176" width="16" height="86" style={paint('winter-fur')} />

      {/* Face */}
      <circle cx="120" cy="116" r="30" style={paint('winter-skin')} />
      <ellipse cx="101" cy="122" rx="6" ry="4.5" style={{ ...paint('winter-cheek'), opacity: 0.55 }} />
      <ellipse cx="139" cy="122" rx="6" ry="4.5" style={{ ...paint('winter-cheek'), opacity: 0.55 }} />
      <path d="M104 110 Q109 104 114 110" fill="none" strokeWidth="3" strokeLinecap="round" style={{ stroke: 'var(--c-winter-ink)' }} />
      <path d="M126 110 Q131 104 136 110" fill="none" strokeWidth="3" strokeLinecap="round" style={{ stroke: 'var(--c-winter-ink)' }} />

      {/* Hat, drawn after the face so the brim sits on the forehead */}
      <path d="M84 94 C86 58 110 38 140 44 C162 48 176 66 182 88 L172 92 C166 78 156 70 144 70 C152 80 156 88 156 94 Z" style={paint('winter-red')} />
      <path d="M144 70 C152 80 156 88 156 94 L150 94 C148 86 145 78 144 70 Z" style={paint('winter-red-shade')} />
      <rect x="80" y="83" width="80" height="18" rx="9" style={paint('winter-fur')} />
      <circle cx="180" cy="92" r="10" style={paint('winter-fur')} />

      {/* Beard, moustache and nose */}
      <path d="M88 118 C84 156 104 184 120 188 C136 184 156 156 152 118 C144 132 134 138 120 138 C106 138 96 132 88 118 Z" style={paint('winter-fur')} />
      <path d="M96 150 C104 168 112 176 120 178 C110 170 104 162 100 150 Z" style={paint('winter-fur-shade')} />
      <ellipse cx="109" cy="131" rx="12" ry="6.5" transform="rotate(-12 109 131)" style={paint('winter-fur')} />
      <ellipse cx="131" cy="131" rx="12" ry="6.5" transform="rotate(12 131 131)" style={paint('winter-fur')} />
      <circle cx="120" cy="124" r="6" style={paint('winter-cheek')} />

      {/* The sign, held up with both mittens */}
      <rect x="22" y="190" width="196" height="64" rx="10" strokeWidth="4" style={{ ...paint('winter-sign'), stroke: 'var(--c-winter-wood)' }} />
      <text x="120" y="219" textAnchor="middle" fontSize="18" fontWeight="700" style={paint('winter-red-shade')}>
        Happy New Year!
      </text>
      <text x="120" y="243" textAnchor="middle" fontSize="16" fontWeight="600" letterSpacing="3" style={paint('winter-green')}>
        ✦ {year} ✦
      </text>
      <circle cx="22" cy="214" r="12" style={paint('winter-green')} />
      <circle cx="218" cy="214" r="12" style={paint('winter-green')} />
      <rect x="10" y="223" width="24" height="8" rx="4" style={paint('winter-fur')} />
      <rect x="206" y="223" width="24" height="8" rx="4" style={paint('winter-fur')} />
      <circle cx="56" cy="200" r="2.5" style={paint('winter-gold')} />
      <circle cx="184" cy="200" r="2.5" style={paint('winter-gold')} />
    </svg>
  );
}
