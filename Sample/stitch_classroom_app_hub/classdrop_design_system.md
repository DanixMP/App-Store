---
name: "ClassDrop Design System"
description: "A tactile, emerald-and-amber mobile design system for ClassDrop, the Mobile Programming classroom APK store."
---

## Overview

ClassDrop is a collaborative classroom AppStore built for Mobile Programming students to publish, test, and showcase their Android APK projects, screenshots, and one-minute demo videos. The visual language balances **Tactile Studio** warmth with **Technical Clarity**—crisp geometric typography, soft mint-tinted neutral surfaces, deep emerald-teal actions, and warm amber highlights for featured student builds.

The interface feels like an inviting, modern student maker lab rather than a sterile enterprise portal. Cards sit on subtle tonal layers with generous breathing room, while a floating pill navigation dock anchors the five core destinations.

## Colors

The palette is anchored in **Emerald Lab** (`#0F766E` / `#005C55`) for primary actions and active navigation states, paired with **Warm Amber** (`#FEA619` / `#855300`) for featured project badges, ratings, and highlights. Neutral surfaces carry a subtle cool-mint tint (`#F7FAF8`) so cards and media stand out cleanly in light mode.

- **Primary:** Deep emerald-teal for primary CTAs, active floating nav pills, and progress indicators.
- **Secondary:** Warm amber for featured app spotlights, star ratings, and class milestones.
- **Tertiary:** Warm terracotta for video duration pills and secondary tags.
- **Surfaces:** Layered mint-tinted neutrals (`surface` -> `surface-container-lowest` -> `surface-container-low` -> `surface-container`) for clear hierarchy without heavy borders.

```yaml
colors:
  success: "#15803D"
  on-success: "#FFFFFF"
  success-container: "#DCFCE7"
  on-success-container: "#14532D"
  warning: "#B45309"
  on-warning: "#FFFFFF"
  warning-container: "#FEF3C7"
  on-warning-container: "#78350F"
  light:
    primary: "#005C55"
    on-primary: "#FFFFFF"
    primary-container: "#0F766E"
    on-primary-container: "#A3FAEF"
    secondary: "#855300"
    on-secondary: "#FFFFFF"
    secondary-container: "#FEA619"
    on-secondary-container: "#684000"
    tertiary: "#7F4025"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#9C573A"
    on-tertiary-container: "#FFE5DB"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#F7FAF8"
    on-background: "#181C1C"
    surface: "#F7FAF8"
    surface-dim: "#D7DBD9"
    surface-bright: "#F7FAF8"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F1F4F3"
    surface-container: "#EBEFED"
    surface-container-high: "#E5E9E7"
    surface-container-highest: "#E0E3E1"
    on-surface: "#181C1C"
    surface-variant: "#D9E5E2"
    on-surface-variant: "#3E4947"
    outline: "#6E7977"
    outline-variant: "#BDC9C6"
    inverse-surface: "#2D3130"
    inverse-on-surface: "#EEF1F0"
    inverse-primary: "#80D5CB"
  dark:
    primary: "#80D5CB"
    on-primary: "#003733"
    primary-container: "#0F766E"
    on-primary-container: "#A3FAEF"
    secondary: "#FFB95F"
    on-secondary: "#472A00"
    secondary-container: "#EE9800"
    on-secondary-container: "#5B3800"
    tertiary: "#FFB598"
    on-tertiary: "#552007"
    tertiary-container: "#9C573A"
    on-tertiary-container: "#FFE5DB"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#101414"
    on-background: "#E0E3E1"
    surface: "#101414"
    surface-dim: "#101414"
    surface-bright: "#363A39"
    surface-container-lowest: "#0B0F0E"
    surface-container-low: "#181C1C"
    surface-container: "#1C2020"
    surface-container-high: "#262B2A"
    surface-container-highest: "#313635"
    on-surface: "#E0E3E1"
    surface-variant: "#3E4947"
    on-surface-variant: "#BDC9C6"
    outline: "#889391"
    outline-variant: "#3E4947"
    inverse-surface: "#E0E3E1"
    inverse-on-surface: "#2D3130"
    inverse-primary: "#006A63"
```

## Typography

ClassDrop pairs **Instrument Sans** for crisp, confident headlines with **Sora** for geometric, highly legible mobile body copy and **Space Mono** for APK version tags, file sizes, and class statistics (`tabular-nums`).

```yaml
typography:
  display-lg:
    fontFamily: "Instrument Sans"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 42px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Instrument Sans"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.4px
  headline-lg:
    fontFamily: "Instrument Sans"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 30px
    letterSpacing: -0.3px
  headline-md:
    fontFamily: "Instrument Sans"
    fontSize: 20px
    fontWeight: 600
    lineHeight: 26px
    letterSpacing: -0.2px
  title-md:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Sora"
    fontSize: 15px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  body-md:
    fontFamily: "Sora"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 19px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Sora"
    fontSize: 13px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0.1px
  label-sm:
    fontFamily: "Sora"
    fontSize: 11px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.2px
  mono-sm:
    fontFamily: "Space Mono"
    fontSize: 11px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Mobile-first single-column fluid grid (`390px` viewport) with `16px` horizontal page margins and a strict `4px` base unit (`8px`, `12px`, `16px`, `24px`). Content sits above a persistent floating bottom navigation dock (`24px` bottom offset, requiring `pb-28` on scrolling `<main>` containers so no card or button is obscured).

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 28px
  page-margin: 16px
```

## Elevation & Depth

ClassDrop uses **Tactile Studio** layering: elevated white cards (`surface-container-lowest`) rest on the mint-tinted `surface` (`#F7FAF8`) with subtle `1px` `outline-variant` hairlines and soft, diffused ambient shadows (`0 8px 24px -6px rgba(0, 92, 85, 0.08)`). The floating bottom navigation bar uses a higher-contrast elevated pill (`surface-container-lowest` with `shadow-lg` and a `1px` `outline-variant` ring) to float cleanly above scrolling content.

## Shapes

Generous, friendly **Tactile Studio** curves: `20px` (`lg`) on app showcase cards and feature banners, `24px` (`xl`) on the floating bottom navigation dock, `12px` (`md`) on app icons and form inputs, and `9999px` (`full`) on filter chips, status badges, and primary pill buttons.

```yaml
rounded:
  sm: 8px
  DEFAULT: 12px
  md: 12px
  lg: 20px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Interactions feel immediate and tactile. Button presses and chip selections respond in `120ms` (`ease-out`), while step transitions in the Publish wizard and tab switches settle in `220ms` (`cubic-bezier(0.2, 0, 0, 1)`). Only `transform`, `opacity`, and color properties animate; layout properties never animate.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
```

## Voice & Content Strategy

- **Tone of voice:** Encouraging, peer-to-peer, and practical—like a helpful lab TA or fellow student developer. Avoid corporate jargon.
- **Capitalisation:** Sentence case for headings, labels, and buttons ("Publish app", "Latest drops", "Class progress").
- **Terminology:** Always use "app" or "build" for student APK submissions, "1-min demo" for video walkthroughs, and "classmates" for peers.
- **Button labels:** Action-oriented verb phrases ("Install APK", "Next step", "Send message", "Upload build").
- **Numbers & metadata:** Use `tabular-nums` for APK file sizes (`14.2 MB`), version strings (`v1.4.0`), and class completion counts (`18 / 24`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Avatar** → `@components/avatar.html` — `avatar-image`, `avatar-editable`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Chip** → `@components/chip.html` — `chip-action`, `chip-input`, `chip-with-icon`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
