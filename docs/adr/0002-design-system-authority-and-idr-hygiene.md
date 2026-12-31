# ADR-0002: Stitch & Design-System Token Authority with Product Hygiene Overrides

- **Status:** Accepted
- **Date:** 2026-12-23

## Context

An audit of the repository's visual design assets revealed a 3-way conflict across design tokens, typography, and screen rules:
1. `docs/design/edc_pos_design_system.md` and all 26 Stitch HTML prototypes (`docs/design/stitch/*`) define fonts `Alata` (display/headline), `Instrument Sans` (UI/body), and `Source Code Pro` (mono), plus palette tokens `primary-container: #ECF0FF`, `surface-subtle: #EFEFF4`, `on-warning-container: #7C2D12`, `error-container: #FFF1F0`, and `on-error: #1D1D1F`.
2. `docs/specs/09` and `verifications/tier1/tokens/` specified `Inter` (`PosSans`) + `JetBrainsMono` (`PosMono`) and slightly different hexes (`#E8F2FD`, `#F2F2F7`, `#9A3412`, `#FEF2F2`).
3. `docs/design/00 - UI-UX Design System & Stitch Direction (Apple-Inspired).md` suggested dark mode for Screen 06, whereas Stitch `pos_register_21..22`, `AGENTS.md`, and `TOK-08` mandate **light mode** for Screen 06.
4. Stitch prototypes also contained specific audit defects: USD currency strings (`$48.50`) on `pos_register_22` (`06B`), missing `← Register` navigation on `pos_register_21..22`, em-dashes (`—`) in several labels, inconsistent store/cashier names across screens, and `on-error: #1D1D1F` on `#FF3B30` red.

## Decision

1. **Stitch + `edc_pos_design_system.md` Govern Tokens, Fonts & Layouts:**
   - `docs/design/edc_pos_design_system.md` and the 26 Stitch prototypes (`docs/design/stitch/*`) are the **canonical source of truth** for visual tokens, typography, spacing, corner radii, and screen layouts.
   - Bundled font families in `assets/fonts/` and `test/flutter_test_config.dart` MUST be **`Alata`**, **`Instrument Sans`**, and **`Source Code Pro`** (replacing `Inter` and `JetBrainsMono` references in `AGENTS.md`, `verifications/`, and `docs/specs/09`).
   - `lib/core/theme/tokens.dart` MUST expose the Stitch palette hexes (`#F5F5F7` canvas, `#FFFFFF` surface-container, `#EFEFF4` surface-subtle, `#0071E3` primary, `#ECF0FF` primary-container, `#1D1D1F` on-surface, `#6E6E73` on-surface-variant, `#E5E5EA` outline-variant, `#34C759`/`#ECFDF5`/`#065F46` success, `#FF9500`/`#FFF7ED`/`#7C2D12` warning, `#FF3B30`/`#FFF1F0`/`#991B1B` error) while maintaining Material 3 `surfaceTintColor: Colors.transparent` and `elevation: 0` (`TOK-05`).
2. **Non-Negotiable Functional & Hygiene Corrections Overriding Stitch Defects:**
   - **Store Currency Everywhere (`TOK-07`, `FIN-01`, `FIN-12`):** Replace hardcoded amounts in `06B` Double-Entry Ledger with integer amounts in the store currency with mandatory `FontFeature.tabularFigures()`.
   - **Intentional Light-Mode Screen 06 (`TOK-08`):** Keep Stitch's light-mode styling on `06A`/`06B`, add the missing **`← Register`** back control in the top staging banner, and preserve horizontal scroll protection (`overflow-x-auto` -> `SingleChildScrollView(Axis.horizontal)`) on the `06B` ledger table.
   - **Single Session Identity:** Harmonize store, register, terminal, and active operator labels across Screens 01–06 via `SessionContext` instead of Stitch's hardcoded per-screen mock names.
   - **Accessibility & Copy Hygiene:** Ensure WCAG-compliant high-contrast text (`#FFFFFF`) on solid `#FF3B30` destructive buttons and adhere to `TOK-07` copy hygiene (avoiding em-dashes in Dart UI copy) and `48dp+` minimum touch targets (`52dp+` preferred for primary cashier controls).
3. **Gate Synchronization:**
   - Update `AGENTS.md` and `verifications/` scripts (`verifications/tier1/tokens/*` and `verifications/tier2/golden_audit_runner.dart`) during bootstrap so deterministic gates validate `Alata` / `Instrument Sans` / `Source Code Pro` and the Stitch token set with zero false positives.

## Consequences

- **Positive:** Eliminates visual mismatch between the 26 Stitch reference screens and Flutter golden tests; the UI renders identically to the approved Stitch design system.
- **Positive:** Prevents broken UX dead-ends (missing `← Register` on Screen 06) and financial invariant violations (USD on `06B`).
- **Follow-up:** Lock exact widget primitives, token names, responsive `390x844` adaptations, and screen-by-screen parity checklists (including flows lacking Stitch mockups such as `03E` Cash Tender and Supervisor PIN modals) in `docs/ui-contract.md` via `/ui-contract`.
