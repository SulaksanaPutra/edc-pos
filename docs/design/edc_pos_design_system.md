---
name: "Apple HIG Modern POS"
description: "Light-mode iPadOS retail POS design system with soft neutral surfaces, hairline card grouping, tabular IDR currency numerals, and 52px+ touch targets."
---

## Overview

Apple HIG Modern POS is a calm, high-clarity point-of-sale interface built for iPadOS landscape retail counters with integrated EDC card and QRIS payment terminals. It pairs a soft neutral `#F5F5F7` canvas with pure white `#FFFFFF` grouped cards separated by `1px` `#E5E5EA` hairline borders, generous whitespace, and `16px–20px` rounded corners.

The interface is **icon-first with minimal copy**, large `52px+` touch targets for rapid cashier tapping, and bold tabular numerals for every Indonesian Rupiah (`Rp`) currency figure. System health (EDC terminal, receipt printer, and offline/exception states) is surfaced through compact, glanceable status pills—never raw backend logs, MAC addresses, WAL mechanics, or diagnostic tables on default screens.

**Do's and Don'ts**
- Do keep default screens in light mode (`#F5F5F7` canvas, `#FFFFFF` cards, `#E5E5EA` hairline borders) with zero drop-shadow clutter.
- Do format all IDR amounts with `tabular-nums` and Indonesian dot thousands separators (e.g., `Rp 150.000`).
- Do enforce `52px+` minimum touch targets on catalog tiles, keypad keys, quantity steppers, and primary checkout actions.
- Don't display raw backend logs, MAC addresses, WAL mechanics, or diagnostic tables on default screens; tuck diagnostics behind compact status pills.
- Don't use decorative gradients, glassmorphism blurs, or dense multi-paragraph copy.

## Colors

The palette uses **Apple Blue** (`#0071E3`) for primary checkout actions and active selection states, grounded on a neutral `#F5F5F7` canvas and `#FFFFFF` grouped cards. Semantic status colors are reserved strictly for terminal and payment states: **System Green** (`#34C759` / `#ECFDF5`) for ready/paid, **System Amber** (`#FF9500` / `#FFF7ED`) for unknown/caution, and **System Red** (`#FF3B30`) for fatal/lockout states.

```yaml
colors:
  primary: "#0071E3"
  on-primary: "#FFFFFF"
  primary-container: "#ECF0FF"
  on-primary-container: "#001B3F"
  surface: "#F5F5F7"
  on-surface: "#1D1D1F"
  on-surface-variant: "#6E6E73"
  surface-container: "#FFFFFF"
  on-surface-container: "#1D1D1F"
  surface-subtle: "#EFEFF4"
  on-surface-subtle: "#1D1D1F"
  outline: "#C7C7CC"
  outline-variant: "#E5E5EA"
  success: "#34C759"
  on-success: "#052E16"
  success-container: "#ECFDF5"
  on-success-container: "#065F46"
  warning: "#FF9500"
  on-warning: "#2B1700"
  warning-container: "#FFF7ED"
  on-warning-container: "#7C2D12"
  error: "#FF3B30"
  on-error: "#1D1D1F"
  error-container: "#FFF1F0"
  on-error-container: "#991B1B"
```

## Typography

Because SF Pro is an Apple system font unavailable on Google Fonts, this system pairs **Alata** for crisp display/headline numerals and **Instrument Sans** for clean Neo-Grotesque UI labels and body copy, with **Source Code Pro** for monospace reference codes when needed. All currency amounts, item counts, and totals use `tabular-nums` for vertical alignment.

```yaml
typography:
  display-lg:
    fontFamily: "Alata"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 42px
    letterSpacing: -0.5px
    fontFeature: "'tnum' 1"
  display-lg-mobile:
    fontFamily: "Alata"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.25px
    fontFeature: "'tnum' 1"
  headline-lg:
    fontFamily: "Alata"
    fontSize: 24px
    fontWeight: 600
    lineHeight: 30px
    letterSpacing: -0.2px
  headline-md:
    fontFamily: "Instrument Sans"
    fontSize: 20px
    fontWeight: 600
    lineHeight: 26px
    letterSpacing: -0.1px
  title-md:
    fontFamily: "Instrument Sans"
    fontSize: 17px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-md:
    fontFamily: "Instrument Sans"
    fontSize: 15px
    fontWeight: 400
    lineHeight: 21px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  label-md:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
  label-sm:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.2px
  overline:
    fontFamily: "Instrument Sans"
    fontSize: 11px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.6px
  mono-sm:
    fontFamily: "Source Code Pro"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
```

### Typography Hierarchy & Container Pairing Rules

| Container / Surface | Allowed Tokens | Recommended Pairing | Disallowed |
| --- | --- | --- | --- |
| Full-screen hero / payment total (`≥ 320px` height or summary card) | `display-lg` (tablet), `display-lg-mobile` (handheld `< 900px`) | `display-lg` / `display-lg-mobile` paired with `label-md` or `body-md` supporting text | Do not pair `display-lg` next to `headline-lg` in the same container; never use `display-lg` inside chips, badges, table rows, or compact list items. |
| Screen / modal header (`TopStatusBar`, `ModalSheet`, `SlideOverDrawer`) | `headline-lg` (major screen title), `headline-md` (modal/drawer title) | `headline-lg` with `body-md` or `label-md` subtitle; `headline-md` with `body-md` description | Do not stack `headline-lg` and `display-lg` on the same header row. |
| Cards, list rows, cart lines (`ProductTile`, `SettingsGroup`, `CartLineRow`) | `title-md`, `body-md`, `label-md`, `label-sm`, `overline` | `title-md` title + `label-md` or `body-md` metadata; `overline` strictly for uppercase grouped-section headers above `SettingsGroup` | Never use `display-lg` or `headline-lg` inside standard list rows or product cards. |
| Controls (`PrimaryButton`, `SecondaryButton`, `FilterChip`, `StatusPill`, `SegmentedControl`) | `label-lg` (primary/secondary CTA ≥ 48dp), `label-md` (tabs/chips), `label-sm` (compact pills/badges) | Match button height to label size (`label-lg` in ≥ 48dp CTAs; `label-sm` in pills/badges) | Never use `body-md` or `overline` as primary button labels, and never use `display-*`/`headline-*` inside chips or pills. |
| Reference codes, RRN, Auth codes, ledger tables, Screen 06 | `mono-sm` | Pair `mono-sm` value with `label-sm` or `label-md` label | Keep `mono-sm` out of marketing/friendly cashier headings and primary CTAs. |

**Enforcement note**: `TOK-03` statically enforces zero raw `fontSize:` literals anywhere in `lib/**` outside `lib/core/theme/tokens.dart`. `TOK-10` statically enforces the container-size and pairing rules above (no `display*`/`headline-lg` in compact controls or rows, no `display*` + `headline-lg` mixing in the same component, `overline` restricted to `SettingsGroup`, and no `body-md`/`overline` in button primitives).

## Layout & Spacing

The iPad landscape register uses a **Split-Pane Grid** (`60%` catalog / keypad workspace on the left, `40%` live order cart & checkout summary on the right) anchored beneath a compact `64px` top status bar. All spacing follows an `8px` base grid (`4px` half-step for micro-alignments), with `16px–20px` outer card padding and `12px–16px` gutters between interactive tiles.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 20px
  section: 24px
  page-margin: 20px
```

## Elevation & Depth

Hierarchy is expressed through **tonal surface contrast and `1px` hairline borders** (`#E5E5EA`) rather than heavy drop shadows. Grouped cards sit cleanly on `#FFFFFF` above the `#F5F5F7` canvas, while active or selected states use `#ECF0FF` tinting or a crisp `#0071E3` border.

## Shapes

All grouped containers, product tiles, and primary action buttons use smooth Apple-style continuous rounded corners (`16px`–`20px` for cards and primary CTAs, `12px` for nested controls and inputs, and `9999px` pill capsules for status indicators and category chips).

```yaml
rounded:
  sm: 8px
  DEFAULT: 12px
  md: 16px
  lg: 20px
  full: 9999px
```

## Motion & Micro-interaction

Interactions are immediate and tactile. Button presses and tile taps respond in `100ms` (`ease-out`), while sheets and mode switches transition smoothly in `220ms` with zero decorative looping animations.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone:** Direct, calm, and scannable—built for fast counter service.
- **Capitalisation:** Sentence case for status pills and helper labels; Title Case for short product names and primary CTA labels (`Hold Order`, `Split Payment`, `Charge Rp 188.700`).
- **Numbers & Currency:** Indonesian Rupiah formatted as `Rp 150.000` with dot thousands separators, `tabular-nums`, and automatic `PPN 11%` tax line-item calculation.
- **Diagnostics:** Never show raw logs, MAC addresses, or WAL internals on the register; summarize device health as compact pills (`EDC Ready`, `Printer Ready`, `1 Exception`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Chip** → `@components/chip.html` — `chip-action`, `chip-input`, `chip-with-icon`
- **Searchbar** → `@components/searchbar.html` — `searchbar-standard`, `searchbar-with-suggestions`
- **Stepper** → `@components/stepper.html` — `stepper-standard`, `stepper-invalid`
