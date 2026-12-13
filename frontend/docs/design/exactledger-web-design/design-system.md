---
name: "ExactLedger — Calm Financial Precision"
description: "A calm, trustworthy iOS financial operations design system pairing warm off-white canvases, crisp white surfaces, dark navy ink, and a restrained teal accent."
---

## Overview

ExactLedger is a native iOS financial operations platform for marketplaces that split payments among sellers, affiliates, processors, and the platform. The interface is designed to feel **precise, calm, and trustworthy**: generous breathing room, clear typographic hierarchy, aligned tabular numerals, and restrained color that reserves semantic hues strictly for financial state.

Inspired by **Apple Human Interface Guidelines (iOS)** and **Editorial Financial Precision**, the system avoids decorative charts, heavy shadows, and visual clutter. Compact summaries expand smoothly into verifiable accounting breakdowns.

## Colors

The palette pairs **warm off-white** backgrounds (`#FAF8F5`) and **pure white** elevated cards (`#FFFFFF`) with **deep navy** ink (`#0B1C33`) and a **restrained teal** accent (`#00595C` / `#0D7377`). Dark mode uses deep midnight navy surfaces (`#081324` / `#0F1D32`) rather than pure black to prevent halation on tabular numbers.

- **Primary (Restrained Teal):** Interactive actions, active tab indicators, and primary CTAs.
- **Success (Forest Green):** Completed payouts, released escrow, and verified ledger states. Always paired with text.
- **Warning (Warm Amber):** Held escrow funds, due releases, and pending clearing batches. Always paired with text.
- **Error (Crimson Red):** Failed requests, invalid credentials, blocked refunds, and destructive confirmations. Always paired with text.

```yaml
colors:
  light:
    primary: "#00595C"
    on-primary: "#FFFFFF"
    primary-container: "#D2F0F1"
    on-primary-container: "#003739"
    secondary: "#3A5463"
    on-secondary: "#FFFFFF"
    secondary-container: "#E2ECF1"
    on-secondary-container: "#1E3442"
    tertiary: "#7A401C"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#FFE1D2"
    on-tertiary-container: "#532201"
    success: "#146C43"
    on-success: "#FFFFFF"
    success-container: "#D7F3E3"
    on-success-container: "#0B462B"
    warning: "#9A4D00"
    on-warning: "#FFFFFF"
    warning-container: "#FDEBD3"
    on-warning-container: "#663200"
    error: "#B42318"
    on-error: "#FFFFFF"
    error-container: "#FEE4E2"
    on-error-container: "#7A160E"
    background: "#FAF8F5"
    on-background: "#0B1C33"
    surface: "#FAF8F5"
    surface-dim: "#EAE5DC"
    surface-bright: "#FFFFFF"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F4F1EB"
    surface-container: "#ECE8E0"
    surface-container-high: "#E4DFD5"
    surface-container-highest: "#DDD7CC"
    on-surface: "#0B1C33"
    surface-variant: "#E6E2DA"
    on-surface-variant: "#435063"
    outline: "#6E7B8C"
    outline-variant: "#D5D0C5"
    inverse-surface: "#16263D"
    inverse-on-surface: "#F4F1EB"
    inverse-primary: "#72CACE"
  dark:
    primary: "#72CACE"
    on-primary: "#003739"
    primary-container: "#0B4D50"
    on-primary-container: "#BDF3F5"
    secondary: "#A5C0CF"
    on-secondary: "#132936"
    secondary-container: "#243C4B"
    on-secondary-container: "#D6E7F0"
    tertiary: "#FFB68E"
    on-tertiary: "#532201"
    tertiary-container: "#6F3814"
    on-tertiary-container: "#FFE1D2"
    success: "#6CE0A6"
    on-success: "#053820"
    success-container: "#0E4F31"
    on-success-container: "#C8F7DF"
    warning: "#FBBF6E"
    on-warning: "#472300"
    warning-container: "#663400"
    on-warning-container: "#FDEBD3"
    error: "#FDA29B"
    on-error: "#550B06"
    error-container: "#7A160E"
    on-error-container: "#FEE4E2"
    background: "#081324"
    on-background: "#E6EDF7"
    surface: "#081324"
    surface-dim: "#050D1A"
    surface-bright: "#1D2C45"
    surface-container-lowest: "#0C182B"
    surface-container-low: "#122138"
    surface-container: "#182944"
    surface-container-high: "#203352"
    surface-container-highest: "#293E60"
    on-surface: "#E6EDF7"
    surface-variant: "#24344D"
    on-surface-variant: "#A8B6CC"
    outline: "#7D8CA3"
    outline-variant: "#2A3B57"
    inverse-surface: "#E6EDF7"
    inverse-on-surface: "#0B1C33"
    inverse-primary: "#00595C"
```

## Typography

**Atkinson Hyperlegible** anchors headlines and large currency figures so characters and digits (`0`/`O`, `1`/`I`, `6`/`8`) are unmistakable at a glance. **Commissioner** provides clean, calm humanist legibility for UI labels, navigation, and dense accounting rows. **Fragment Mono** renders settlement references, journal IDs, and configuration version tags.

All currency figures, percentages, timestamps, and ledger columns must use `tabular-nums` (`font-feature: "tnum" 1`).

```yaml
typography:
  display-lg:
    fontFamily: "Atkinson Hyperlegible"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 42px
    letterSpacing: -0.5px
    fontFeature: "tnum"
  display-lg-mobile:
    fontFamily: "Atkinson Hyperlegible"
    fontSize: 30px
    fontWeight: 700
    lineHeight: 36px
    letterSpacing: -0.3px
    fontFeature: "tnum"
  headline-lg:
    fontFamily: "Atkinson Hyperlegible"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.25px
    fontFeature: "tnum"
  headline-md:
    fontFamily: "Atkinson Hyperlegible"
    fontSize: 22px
    fontWeight: 700
    lineHeight: 28px
    letterSpacing: -0.15px
    fontFeature: "tnum"
  title-lg:
    fontFamily: "Atkinson Hyperlegible"
    fontSize: 18px
    fontWeight: 700
    lineHeight: 24px
    letterSpacing: 0px
    fontFeature: "tnum"
  title-md:
    fontFamily: "Commissioner"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
    fontFeature: "tnum"
  body-lg:
    fontFamily: "Commissioner"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Commissioner"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
    fontFeature: "tnum"
  body-sm:
    fontFamily: "Commissioner"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0.1px
    fontFeature: "tnum"
  label-lg:
    fontFamily: "Commissioner"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "Commissioner"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.2px
  label-sm:
    fontFamily: "Commissioner"
    fontSize: 11px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.3px
  mono-md:
    fontFamily: "Fragment Mono"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 18px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "Fragment Mono"
    fontSize: 11px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Screens target a **390px iPhone viewport** using a single-column **Fluid Grid** with `16px` horizontal page margins, `12px`–`16px` vertical section gaps, and `16px` internal card padding. Native iOS safe areas are respected via top status bar spacing and bottom tab bar clearance.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 24px
  page-margin: 16px
```

## Elevation & Depth

Hierarchy relies on **tonal surface layering** and **hairline 1px separators** (`outline-variant`) rather than drop shadows. On light mode, pure white cards (`surface-container-lowest`) sit cleanly over the warm off-white canvas (`background`). Interactive sheets and modal overlays use subtle elevation with a dark scrim.

## Shapes

Corner radii are modest and native to iOS grouped lists and cards: `12px` (`md`) for primary cards and grouped list containers, `10px` (`DEFAULT`) for inputs and buttons, and `9999px` (`full`) for status pills and segmented currency selectors.

```yaml
rounded:
  sm: 6px
  DEFAULT: 10px
  md: 12px
  lg: 16px
  xl: 20px
  full: 9999px
```

## Motion & Micro-interaction

Motion is crisp and understated, honoring `prefers-reduced-motion`. Tab switches and disclosures resolve quickly; confirmation sheets decelerate smoothly into view.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 160ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone:** Calm, factual, and transparent. Never use hype, exclamation marks, or vague reassurance.
- **Capitalisation:** Sentence case for headings, labels, and buttons (`Confirm release`, `Export CSV`, `Simulated bank confirmation`).
- **Currency & Precision:** Never combine USD, JPY, and KWD into one total. Preserve currency precision strictly: USD with 2 decimal places (`USD 250.00`), JPY with 0 decimal places (`JPY 42,800`), KWD with 3 decimal places (`KWD 124.500`).
- **Simulated Clearing:** Always label simulated bank statement confirmations explicitly as `Simulated bank confirmation` and distinguish `Prepare`, `Export CSV`, and `Confirm`.
- **Do's and Don'ts:**
  - Do pair every semantic color (green, amber, red) with a text label or icon.
  - Do keep beneficiary allocations visually nested under their parent allocation so amounts are never double-counted.
  - Don't combine multiple currencies into a single aggregate figure.
  - Don't imply that exporting a CSV executes a bank transfer.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
- **Tabs** → `@components/tabs.html` — `tabs-horizontal`, `tabs-with-icon`
