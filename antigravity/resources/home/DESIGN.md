---
name: Kinetic Dark
colors:
  surface: '#131313'
  surface-dim: '#131313'
  surface-bright: '#393939'
  surface-container-lowest: '#0e0e0e'
  surface-container-low: '#1c1b1b'
  surface-container: '#201f1f'
  surface-container-high: '#2a2a2a'
  surface-container-highest: '#353534'
  on-surface: '#e5e2e1'
  on-surface-variant: '#c4c9ac'
  inverse-surface: '#e5e2e1'
  inverse-on-surface: '#313030'
  outline: '#8e9379'
  outline-variant: '#444933'
  surface-tint: '#abd600'
  primary: '#ffffff'
  on-primary: '#283500'
  primary-container: '#c3f400'
  on-primary-container: '#556d00'
  inverse-primary: '#506600'
  secondary: '#bdf4ff'
  on-secondary: '#00363d'
  secondary-container: '#00e3fd'
  on-secondary-container: '#00616d'
  tertiary: '#ffffff'
  on-tertiary: '#21323e'
  tertiary-container: '#d2e5f5'
  on-tertiary-container: '#556774'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#c3f400'
  primary-fixed-dim: '#abd600'
  on-primary-fixed: '#161e00'
  on-primary-fixed-variant: '#3c4d00'
  secondary-fixed: '#9cf0ff'
  secondary-fixed-dim: '#00daf3'
  on-secondary-fixed: '#001f24'
  on-secondary-fixed-variant: '#004f58'
  tertiary-fixed: '#d2e5f5'
  tertiary-fixed-dim: '#b6c9d8'
  on-tertiary-fixed: '#0b1d29'
  on-tertiary-fixed-variant: '#374956'
  background: '#131313'
  on-background: '#e5e2e1'
  surface-variant: '#353534'
typography:
  display-lg:
    fontFamily: Lexend
    fontSize: 40px
    fontWeight: '700'
    lineHeight: 48px
    letterSpacing: -0.02em
  headline-md:
    fontFamily: Lexend
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
    letterSpacing: -0.01em
  body-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
    letterSpacing: '0'
  body-sm:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
    letterSpacing: '0'
  label-bold:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '700'
    lineHeight: 16px
    letterSpacing: 0.05em
  stat-lg:
    fontFamily: Lexend
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 32px
    letterSpacing: -0.02em
rounded:
  sm: 0.125rem
  DEFAULT: 0.25rem
  md: 0.375rem
  lg: 0.5rem
  xl: 0.75rem
  full: 9999px
spacing:
  base: 4px
  xs: 8px
  sm: 12px
  md: 16px
  lg: 24px
  xl: 32px
  xxl: 48px
  margin-mobile: 20px
  gutter-mobile: 12px
---

## Brand & Style

The design system is engineered for peak performance and mental clarity. It targets fitness enthusiasts who value precision, data, and a "no-distractions" environment. The atmosphere is professional and high-energy, utilizing a **Modern Minimalist** style with high-contrast accents to drive action.

The UI leans into a "Dark Mode First" philosophy, reducing eye strain during early morning or late-night workouts while making performance data pop. Visual interest is generated through purposeful use of vibrant color against deep monochromatic backgrounds, creating a digital environment that feels like a premium gym—focused, elite, and powerful.

## Colors

The palette is built on a "Void" foundation—an ultra-dark background that provides infinite depth.
- **Primary (Electric Green):** Used exclusively for primary calls-to-action, progress bars, and active states. It represents energy and "go" time.
- **Secondary (Neon Blue):** Reserved for data visualization, secondary metrics, and informational icons to differentiate from actionable elements.
- **Neutral Scale:** Uses a range of deep grays to define hierarchy. Backgrounds are nearly black, while cards and surfaces use slightly lighter grays to create a sense of layering without relying on heavy shadows.

## Typography

This design system utilizes **Lexend** for headlines and data points. Lexend was specifically designed for reading proficiency and its geometric, athletic character perfectly matches the fitness vertical. For body copy and functional labels, **Inter** provides a neutral, highly legible secondary typeface.

Large "Stat" styles are optimized for quick glances during movement. Headlines use tighter letter-spacing for a bold, aggressive look, while labels use uppercase styling with increased tracking to ensure clarity at small sizes.

## Layout & Spacing

The layout follows a **Fluid Grid** model optimized for thumb-reach and mobility. 
- **Margins:** A generous 20px side margin ensures content doesn't feel cramped against the bezel.
- **Rhythm:** An 8px linear scale is used for all spacing. 
- **Touch Targets:** A minimum 48px height is strictly enforced for all interactive elements to accommodate sweaty or moving hands.
- **Verticality:** Content is stacked in cards with consistent 16px gaps, prioritizing a single-column flow that is easy to navigate with one hand.

## Elevation & Depth

Hierarchy is established through **Tonal Layers** rather than traditional shadows. In a dark-mode-first system, depth is conveyed by "lifting" elements toward the light source, making them lighter in color.

1.  **Level 0 (Background):** Deepest black (#131313).
2.  **Level 1 (Cards/Containers):** Dark gray (#201f1f).
3.  **Level 2 (Active/Hover States):** Medium gray (#353534).

Subtle **Low-contrast outlines** (1px solid border at 10% white opacity) are used on cards to maintain definition against the background without adding visual clutter.

## Shapes

The shape language is **Soft**, using a consistent 0.5rem (8px) radius for primary cards and buttons. This provides a clean, disciplined aesthetic that feels modern and premium rather than overly "bubbly."

- **Cards:** Use `rounded-lg` (0.75rem / 12px) for a clean data container.
- **Buttons:** Use `rounded-DEFAULT` (0.5rem / 8px) for high-priority actions.
- **Inputs:** Use a consistent `rounded-sm` (0.25rem / 4px) for structural clarity.

## Components

- **Primary Buttons:** High-energy Electric Green backgrounds with black text. No shadows; the color itself provides the "pop." Full-width on mobile for maximum accessibility.
- **Cards (QCard Style):** Elevated surfaces with a 12px (rounded-lg) border-radius. Internal padding should be a consistent 20px. Used for workout summaries, heart rate graphs, and progress tracking.
- **Input Fields:** Dark gray background (#201f1f) with a subtle 1px border. On focus, the border transitions to the Primary Accent color. 
- **Progress Bars:** Use a thick (8px+) track. Background track is a low-opacity version of the accent or a dark gray. The active progress is a solid Electric Green or a Green-to-Blue gradient.
- **Data Chips:** Small, pill-shaped tags used for workout categories (e.g., "HIIT", "Strength"). They use low-opacity accent backgrounds with high-saturation text.
- **Activity Rings/Circular Progress:** Used for daily goals, utilizing a 12px stroke width to ensure visibility from a distance.