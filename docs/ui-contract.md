# UI & Integration Contract

This document is the permanent, whole-product UI and integration baseline for
POS. It bridges the Stitch visual prototypes, the Apple HIG Modern POS design
system, the domain model, and the Architecture Decision Records so shared UI
primitives, app-shell variants, cross-screen state, responsive breakpoints, and
screen/modal parity are locked once for the entire product.

---

## 1. Visual Source Precedence & Resolved Contradictions

### 1.1 Governing Source Hierarchy

When visual mockups, legacy narrative specs, and domain documents differ,
sources govern in this exact order:

1. **Data Semantics, Financial Math, State Machines & Security Gates:**
   - `docs/domain-model.md`, `docs/glossary.md`,
     `docs/adr/0001-hexagonal-flutter-client-and-toolchain.md`,
     `docs/adr/0002-design-system-authority-and-idr-hygiene.md`,
     `docs/adr/0003-financial-math-double-entry-ledger-and-eod.md`, and
     `docs/adr/0004-monotonic-payment-fsm-saga-and-security-rbac.md` are
     authoritative for integer IDR math, Banker's Rounding, Chart of Accounts
     codes, 10-state `PaymentLegState` transitions, monotonic timers, offline
     risk caps, PIN lockout ladders, RBAC elevation, and 3-way EOD
     reconciliation rules.
2. **Design Tokens (Colors, Typography, Spacing, Corner Radii & Motion):**
   - `docs/design/edc_pos_design_system.md` +
     `docs/adr/0002-design-system-authority-and-idr-hygiene.md` are
     authoritative and materialize exclusively in `lib/core/theme/tokens.dart`
     and `lib/core/theme/theme.dart` (enforced by `TOK-01..08`).
3. **Spatial Placement, Screen Composition & Visual Hierarchy:**
   - The 26 Stitch prototypes (`docs/design/stitch/open_shift_1..4/` and
     `docs/design/stitch/pos_register_1..22/`, both `screen.png` and
     `code.html`) govern spatial layout, grouping, control placement, and
     progressive disclosure, subject only to the explicit hygiene and accounting
     overrides in Section 1.2.
4. **Screen & Architecture Specs (`docs/specs/00..09`):**
   - Provide detailed behavioral flows, Hexagonal port contracts, and
     deterministic verification criteria, superseded wherever `ADR-0001..0005`
     resolved earlier draft conflicts.

### 1.2 Resolved Design-to-Domain Contradictions

| Area                                            | Conflict Across Sources                                                                                                                                                                                                                                                                                   | Canonical UI Contract Resolution                                                                                                                                                                                                                                                                                                                                                                                                     |
| ----------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Font Families & Golden Harness**              | `docs/design/edc_pos_design_system.md` and all 26 Stitch `code.html` files specify `Alata`, `Instrument Sans`, and `Source Code Pro`, whereas `docs/specs/09` and `verifications/tier2/golden_audit_runner.dart` referenced `Inter`/`JetBrainsMono` under logical aliases `PosSans` and `PosMono`.        | Bundle **`Alata`** (display/headline), **`Instrument Sans`** (title/body/label), and **`Source Code Pro`** (monospace) in `assets/fonts/` (`ADR-0002`). Load them in `test/flutter_test_config.dart` (retaining/synchronizing logical font aliases `PosDisplay`/`Alata`, `PosSans`/`Instrument Sans`, and `PosMono`/`Source Code Pro` with `obscureText: false`) so `UI-01` and `UI-02` render 1:1 with Stitch and zero Ahem blocks. |
| **Color Palette & Destructive Contrast**        | `docs/specs/09` listed `#E8F2FD` / `#F2F2F7` / `#FEF2F2`, while Stitch Tailwind configs define `#ECF0FF` (`primary-container`), `#EFEFF4` (`surface-subtle`), `#FFF1F0` (`error-container`), and `on-error: #1D1D1F`.                                                                                     | Adopt the Stitch + `docs/design/edc_pos_design_system.md` hex palette in `lib/core/theme/tokens.dart` (`ADR-0002`), **except** override `onError` on solid `#FF3B30` destructive buttons to `#FFFFFF` (matching `pos_register_20/screen.png` and satisfying `UI-05` WCAG contrast). Disable Material 3 lavender tinting via `surfaceTintColor: Colors.transparent` and `elevation: 0` (`TOK-05`).                                    |
| **Screen 06 Polarity, Back Nav & Clipping**     | `docs/design/00 - UI-UX Design System & Stitch Direction (Apple-Inspired).md` suggested dark mode for Screen 06; Stitch `pos_register_21..22` used light mode but omitted back navigation and clipped `"Cryptographic Hash"` on `06B`.                                                                    | Screen 06 (`06A` and `06B`) is **strictly Light Mode** (`#F5F5F7` canvas, `#FFFFFF` cards, `#EFEFF4` subtle inset), adds a mandatory **`← Register`** button at the leading edge of the amber staging guard banner, and wraps the `06B` ledger table in `SingleChildScrollView(scrollDirection: Axis.horizontal)` (`TOK-08`, `AGENTS.md`).                                                                                           |
| **IDR Currency & Copy Hygiene**                 | Stitch `pos_register_22` (`06B`) rendered USD strings (`$48.50`, `$1.45`, `$12.00`); Stitch `pos_register_10`, `13`, `21` used em-dashes (`—`) in titles/banners (`Reading Chip — Do Not Remove`, `Card Declined — Reversing Leg 1 Automatically`, `STAGING / CHAOS MODE ONLY — DISABLED IN PRODUCTION`). | **Zero USD (`$`) strings and zero em-dashes (`—`)** anywhere in `lib/` (`TOK-07`, `FIN-01`). All amounts use `PosCurrencyText` with `int` minor units (`Rp XX.XXX`) and `FontFeature.tabularFigures()` (`TOK-04`). Replace em-dashes in UI copy with `:` or `·` (e.g., `Reading Chip: Do Not Remove`, `Card Declined: Reversing Leg 1 Automatically`, `STAGING / CHAOS MODE ONLY · DISABLED IN PRODUCTION`).                         |
| **Chart of Accounts Labels in UI**              | Stitch `pos_register_3` (`02C`) used `4001 Sales · 2105 PPN Output`; `pos_register_20` (`05C`) used `1010-01 Merchant Checking`; `pos_register_22` (`06B`) used `1010 (Clearing) -> 4000 (Rev)`.                                                                                                          | Every ledger disclosure (`02C`, `05C`, `06B`) renders the canonical 9-account CoA (`ADR-0003`): `1010-CASH`, `1020-MERCHANT_CLEARING`, `1030-WALLET_ESCROW`, `2010-TAX_PAYABLE`, `2020-UNSETTLED_HOLD`, `2030-CUSTOMER_DEPOSITS`, `4010-GROSS_SALES`, `5010-MDR_EXPENSE`, and `5020-ROUNDING_ADJ`.                                                                                                                                                             |
| **Session Identity Harmonization**              | Stitch hardcoded different store and cashier labels per mockup (`Jakarta Grand Central · #104` + `Sarah Kusuma` on `01A`; `Kala Roastery · Reg 01` + `Rina S.` on `02A`; `Sarah K.` on `04A`; `Dimas R.` on `05A`/`05C`).                                                                                 | All top bars, drawers, receipts, and audit rows bind to a single runtime `SessionContext` (`TerminalConfig`: `Kala Roastery`, `Branch #104`, `Reg 01`, `AGT-9942`; active `ShiftSession` and authenticated `Operator`). Transaction history rows display the operator recorded on that `Order.operatorId`.                                                                                                                           |
| **Top Bar Spatial Scope (No False Global Bar)** | Individual screens have distinct top bars across the 26 Stitch mockups (e.g., `1 Exception` appears only on `02A..02I`; `Online` / `Offline · 3 Queued` appears on `04A..04C`; `Step 2 of 2` appears on `03A..03D`; `Batch #402 · Open` appears on `05A..05D`).                                           | Do **not** invent a single kitchen-sink global navbar across all routes. `PosTopStatusBar` exposes 5 route-specific variants matching Stitch spatial placement (see Section 3.1).                                                                                                                                                                                                                                                    |
| **EOD 3-Way Math & Closure Gate (`05D`)**       | Stitch `pos_register_19` (`05D`) showed identical `84 txns / Rp 12.450.000` across WAL, EDC Batch, and Acquirer despite Cash/QRIS sales, and left `Settle Batch #402 & Close Shift` enabled while `Exceptions (3)` was open.                                                                              | `05D` displays truthful **per-rail 3-way reconciliation** (Card: WAL vs. EDC vs. Acquirer; QRIS/E-Wallet: WAL vs. Acquirer with `EDC = N/A`; Cash: WAL vs. Counted Cash with `EDC/Acquirer = N/A`). `Settle Batch & Close Shift` is **hard-disabled** when `openExceptions > 0` or `heldOrders > 0`, and requires Supervisor PIN + `EOD_VARIANCE_APPROVED` when variance `!= 0` (`ADR-0003`).                                        |
| **Chaos Toggle Count & Boot Bypass Timer**      | Stitch `pos_register_21` (`06A`) rendered 12 fault toggles; Stitch `open_shift_3` (`01C`) rendered `Supervisor Exception Bypass` immediately visible during inquiry.                                                                                                                                      | `06A` renders all **15 runtime-injectable fault toggles** in a scrollable left pane (`ADR-0004`). On `01C`, `Supervisor Exception Bypass` remains locked/disabled until the **`15-second` monotonic inquiry timeout** elapses (`DualClock.monotonicMs`), then requires Supervisor PIN + `BOOT_RECOVERY_DEFERRED`.                                                                                                                    |

### 1.3 Canonical Design Token Reference (`lib/core/theme/tokens.dart`)

These are the default tenant's values. A tenant overrides only the tokens it
needs through `PosTenantProfile.tokens` (`PosTokenSet`): `palette`, `typography`,
`spacing`, `iconSizes`, `radii`, `motion`, and `shadows`. `PosTokenResolver`
serves the active tenant's values to `PosColors`, `PosTypography`, `Spacing`,
`PosIconSize`, `Radii`, `Motion`, and `PosShadows`.

Lumina uses `DM Sans` (`LuminaSans`) and `Fraunces` (`LuminaDisplay`), bundled in
`assets/fonts/` with their OFL licenses. `PosCurrencyText` applies
`tabularFigures()` to digits only, because some fonts, such as `DM Sans`, also
widen the dot and space.

A tenant can also replace the content of the catalog card. Implement
`CatalogCardCapability` in
`lib/tenants/<tenant>/features/register/capabilities/<tenant>_product_card_capability.dart`,
register it in the tenant module, and list its id in `enabledCapabilities` in
place of `product_card`. The cart lines work the same way through
`CartItemsCapability` (`cart_items`). A store can enable `cart_table` instead to
show the cart as dishes on a table. Positions come from `CartTableLayout`, and
the pictures and their sizes come from `GET /v1/tenants/<id>/table-scene`. It
shows the normal list on phones and when the table cannot load. Kolam Senja
uses it. `ProductTile` keeps the tap, haptics, size, and screen
reader label for every tenant. Every tenant component must follow the interface
of the default one it replaces (`ARCH-21`), and a tenant can only override
tokens that already exist (`TOK-14`).

A store may use a dark palette, as Kolam Senja does. `PosTheme` picks the
brightness from `surface`. Draw payment and booking codes with
`PosColors.codeForeground` on `PosColors.codeBackground`, and shadows with
`PosColors.shadow`, so they still work in the dark.

- **Color Tokens (`PosColors`):**
  - Surfaces & Borders: `surface` / canvas `#F5F5F7`, `surfaceContainer`
    `#FFFFFF`, `surfaceSubtle` `#EFEFF4`, `outline` `#C7C7CC`, `outlineVariant`
    `#E5E5EA`.
  - Ink: `onSurface` `#1D1D1F` (never `#000000`), `onSurfaceVariant` `#6E6E73`.
  - Brand Primary: `primary` `#0071E3`, `onPrimary` `#FFFFFF`,
    `primaryContainer` `#ECF0FF`, `onPrimaryContainer` `#001B3F`.
  - Semantic Success: `success` `#34C759`, `onSuccess` `#052E16`,
    `successContainer` `#ECFDF5`, `onSuccessContainer` `#065F46`.
  - Semantic Warning: `warning` `#FF9500`, `onWarning` `#2B1700`,
    `warningContainer` `#FFF7ED`, `onWarningContainer` `#7C2D12`.
  - Semantic Error: `error` `#FF3B30`, `onError` `#FFFFFF` (high-contrast
    override on solid fills), `errorContainer` `#FFF1F0`, `onErrorContainer`
    `#991B1B`.
- **Typography Scale (`PosTypography`):**
  - `displayLg` (`Alata`, `36sp`, w700, line-height `42`, tracking `-0.5`,
    `tabularFigures`), `displayLgMobile` (`Alata`, `28sp`, w700, line-height
    `34`, tracking `-0.25`, `tabularFigures`), `headlineLg` (`Alata`, `24sp`,
    w600, line-height `30`), `headlineMd` (`Instrument Sans`, `20sp`, w600),
    `titleMd` (`Instrument Sans`, `17sp`, w600), `bodyMd` (`Instrument Sans`,
    `15sp`, w400), `labelLg` (`Instrument Sans`, `16sp`, w600), `labelMd`
    (`Instrument Sans`, `14sp`, w500), `labelSm` (`Instrument Sans`, `12sp`,
    w600, tracking `+0.2`), `monoSm` (`Source Code Pro`, `13sp`, w500,
    `tabularFigures`).
- **Spacing (`Spacing`) & Radii (`Radii`):**
  - Spacing (`4dp` half-step / `8dp` grid): `xs: 4`, `sm: 8`, `md: 12`,
    `lg: 16`, `xl: 20`, `section: 24`, `pageMargin: 20` (`16` on `< 900dp`).
  - Corner Radii: `sm: 8dp`, `control: 12dp`, `card: 16dp`, `sheet: 20dp`,
    `heroCard: 24dp`, `pill: 9999dp`.

---

## 2. Shared UI Primitive Inventory

All feature screens, modals, drawers, and popovers under `lib/features/**` MUST
compose these shared primitives. Per `ARCH-03`, files in
`lib/core/ui/primitives/` MUST remain stateless/pure UI (zero imports of
`lib/features/`, `lib/adapters/`, `lib/ports/`, `flutter_bloc`, or `get_it`).

### 2.1 Atomic Primitives (`lib/core/ui/primitives/`)

| Primitive                                                  | Mechanism / Base                                                                                                                                     | Required Variants & Accessibility                                                                                                                                                                                                                                                                            | Anti-Duplication Rule                                                                                                              |
| ---------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------- |
| `PosSurfaceCard` (`surface_card.dart`)                     | Stateless `Material`/`DecoratedBox` wrapper (`#FFFFFF`, `1px` `#E5E5EA` hairline border, zero M3 surface tint, zero elevation)                       | Variants: static container, interactive tap target (`InkWell` bounded by `Radii.card` / `sheet`, `100ms` hover/press feedback, `Semantics(button: true)` when `onTap != null`).                                                                                                                              | Forbid raw `Card(...)` or ad-hoc bordered white `Container` trees in `lib/features/**` (`TOK-01`, `TOK-02`, `TOK-05`).             |
| `PosInsetContainer` (`inset_container.dart`)               | Stateless `#EFEFF4` (`surfaceSubtle`) grouped inset container (`12dp` default radius, optional `1px` `#E5E5EA` border)                               | Variants: float summary box (`01A`), remaining balance banner (`02B`), refund availability strip (`05C`), segmented track, quiet-zone frame.                                                                                                                                                                 | Forbid raw grey `Container(decoration: BoxDecoration(...))` insets in feature widgets.                                             |
| `PosPrimaryButton` (`primary_button.dart`)                 | Custom accessible button (`#0071E3` fill, `#FFFFFF` `labelLg` text, `12dp–16dp` radius, explicit `minHeight: 52.0` / `>= 48.0dp` floor for `TOK-06`) | States: `enabled`, `disabled` (`40%` opacity), `isLoading` (inline `18dp` white spinner), `isLocked` (lock icon + disabled), built-in `750ms` single-flight tap guard option; labeled `Semantics(button: true, enabled: ...)`.                                                                               | Forbid raw `ElevatedButton`, `FilledButton`, or `GestureDetector` primary CTAs in `lib/features/**`.                               |
| `PosSecondaryButton` (`secondary_button.dart`)             | Outlined `#FFFFFF` / `#EFEFF4` surface button (`1px` `#E5E5EA` border, `#1D1D1F` text, `minHeight: 48.0` / `52.0` for primary cashier actions)       | Variants: standard (`Hold Order`, `Split Payment`, `Reprint`, `Switch Printer`), `isLocked` (`Cancel Transaction` / `Force Reversal Inquiry` with leading lock icon, muted `#EFEFF4` fill, `Semantics(enabled: false)`).                                                                                     | Forbid raw `OutlinedButton` or unstyled `TextButton` substitutes for bordered actions.                                             |
| `PosDestructiveButton` (`destructive_button.dart`)         | Semantic `#FF3B30` action button (`minHeight: 48.0` for primary actions, `40.0+` for compact row actions with `48dp` hit slop)                       | Variants: `solid` (`#FF3B30` fill + `#FFFFFF` text on `05C` `Void` / `Issue Refund`), `outlined` (`#FF3B30` border/text on `05A` `Auto-Refund` / `Void & Refund Cash`), `tonal` (`#FFF1F0` fill + `#991B1B` text on `06A`/`06B` `Reset Sandbox DB`), `textOnly` (`02F` `Discard`).                           | Forbid custom red buttons with `#1D1D1F` low-contrast ink (`UI-05`).                                                               |
| `PosStatusPill` (`status_pill.dart`)                       | Capsule (`9999dp`) status badge (`minHeight: 32dp` visual with `48dp` tap target padding when interactive)                                           | Tones: `ready` (green dot), `warning` (amber fill/border + dot), `critical` (red fill/border), `offline` (amber/muted), `info` (blue soft), `neutral`; optional trailing chevron and `Semantics` live status label.                                                                                          | Forbid hand-rolled dot+pill `Row` widgets in screen headers or tables.                                                             |
| `PosCountBadge` (`count_badge.dart`)                       | Compact capsule counter (`9999dp`, `FontFeature.tabularFigures()`)                                                                                   | Tones: `primarySoft` (`4 items`), `neutral` (`Held (2)`), `warning` (`1`), `successSoft` (`+1 Added`).                                                                                                                                                                                                       | Single counter badge across cart headers, drawers, and popovers.                                                                   |
| `PosIconBadge` (`icon_badge.dart`)                         | Rounded (`12dp`) or circular icon/avatar container (`36dp`, `44dp`, `48dp`, `64dp`)                                                                  | Tones: `primarySoft`, `neutralSubtle`, `successSoft`, `warningSoft`, `criticalSoft`, `solidPrimary` (operator initials avatar like `SK` / `RS`).                                                                                                                                                             | Forbid raw icon circle/square `Container` wrappers in tiles and modals.                                                            |
| `PosSegmentedControl<T>` (`segmented_control.dart`)        | Accessible generic segmented tab switcher (`#EFEFF4` track, sliding/active `#FFFFFF` pill with `1px` `#E5E5EA` border)                               | Variants: `52dp` cashier mode switcher (`02A` `Catalog` / `Keypad`), `40dp` view tabs (`04A` `WhatsApp` / `SMS` / `Email`; `04C` `All Queued` / `Declined Replays`; `05A..05D` 3-tab console; `06A`/`06B` `FSM Stream` / `Double-Entry Ledger`); exposes `Semantics(selected: true)`.                        | Forbid raw `TabBar` with Material underline indicators or custom toggle rows.                                                      |
| `PosFilterChip` (`filter_chip.dart`)                       | Selectable `9999dp` pill (`minHeight: 48.0` / `52.0` on Register `02A`, `40.0` with `48dp` hit target on History `05B`)                              | Active styles: `primarySoft` (`#ECF0FF` fill + `#0071E3` border for `02A` categories, `01A` float presets, and `02A` `None` / `Member 10%` discount toggle), `highContrastInk` (`#1D1D1F` fill + `#FFFFFF` text for `05B` batch filters).                                                                    | Forbid raw `FilterChip` / `ChoiceChip` with default Material 3 checkmarks and surface tints.                                       |
| `PosCurrencyText` (`currency_text.dart`)                   | Pure `int amountMinor` text widget in the store currency from `StoreMoneyScope`                                                        | Mandatory `FontFeature.tabularFigures()` (`TOK-04`); formats Indonesian dot thousands (`Rp 163.836`, `-Rp 16.400`, `+Rp 0`); compile-time `int` parameter rejects `double`/`num` (`FIN-01`).                                                                                                                 | **Hard rule (`TOK-04`):** Raw `'Rp '` string interpolation in `lib/features/**` fails CI.                                          |
| `PosQtyStepper` (`qty_stepper.dart`)                       | Grouped `#EFEFF4` stepper (`1px` `#E5E5EA` border) with `-` and `+` buttons and tabular integer count                                                | Minimum `44x44dp` visual buttons (`>= 48dp` accessible hit zone), `Semantics` labels `Decrease quantity for <item>` and `Increase quantity for <item>`; decrement at `1` removes line item.                                                                                                                  | Single quantity control across `02A` cart panel and `390x844` cart bottom sheet.                                                   |
| `PosSearchField` (`search_field.dart`)                     | Styled `TextField` (`#FFFFFF` fill, `1px` `#E5E5EA` border, `#0071E3` focus ring, `12dp` radius, `52–60dp` height on `02A`, `48dp` on `05B`)         | Leading search icon, clear button when non-empty, optional trailing `48x48dp` `#0071E3` `qr_code_scanner` action button (`onScanTap`).                                                                                                                                                                       | Forbid raw unstyled `TextField` search bars in catalog or transaction history.                                                     |
| `PosNumericKeypad` (`numeric_keypad.dart`)                 | Tactile 3x4 keypad grid enforcing explicit `height >= 56.0` / `64.0` (`>= 48.0dp` floor for `TOK-06`)                                                | Modes: `pinCircular` (`64x64dp` circular `#EFEFF4` digit keys + `Clear` + backspace, optional `randomizeDigits` anti-shoulder-surfing shuffle for `01A` and PIN modals) and `currencyGrid` (`56dp` `12dp`-radius keys with `000`, `0`, backspace for `02E` and `03E`).                                       | Forbid duplicate numeric keypad grids across `01A`, `02E`, `03E`, `TerminalLockModal`, and `SupervisorElevationModal`.             |
| `PosPinDots` (`pin_dots.dart`)                             | 6-dot obscured passcode indicator (`length: 6` fixed per `ADR-0004`)                                                                                 | States: `0..6` filled `#1D1D1F` dots / hollow `#C7C7CC` rings, error shake + `#FF3B30` tint + live attempt warning caption; `Semantics` announces entered digit count without leaking digits.                                                                                                                | Single passcode indicator across `01A`, `TerminalLockModal`, and `SupervisorElevationModal`.                                       |
| `PosIosSwitch` (`ios_switch.dart`)                         | Accessible `48x28dp` (`>= 48dp` tap target wrapper) iOS-style toggle switch                                                                          | Active track `#FF9500` (amber chaos armed state on `06A`/`06B`) or `#0071E3` (standard toggle such as PIN keypad randomization), `#FFFFFF` thumb, mandatory `semanticLabel`.                                                                                                                                 | Forbid raw Material `Switch` with oversized M3 thumb outlines.                                                                     |
| `PosSettingsGroup` & `KeyValueRow` (`settings_group.dart`) | Grouped Apple-style key-value list (`11sp` uppercase section header + bordered `#EFEFF4`/`#FFFFFF` card with `1px` `#E5E5EA` dividers)               | Supports leading semantic icon, label, right-aligned value (`Instrument Sans` or `Source Code Pro` `isMonoValue: true`), and trailing status icon/pill.                                                                                                                                                      | Used uniformly on `01B`, `01C`, `02C`, `05C`, and `06A` fault groups.                                                              |
| `PosCalloutBanner` (`callout_banner.dart`)                 | Semantic alert card (`12dp–16dp` radius, `1px` semantic border)                                                                                      | Tones: `warning` (`01C` header, `02D` EDC disconnected, `04B` Printer fault, `06A` Staging banner), `success` (`02G` `+1 Added`, `05D` 3-Way Match Verified), `critical` (`05D` EOD discrepancy / hard block), `info` (`01C` probing status, `02F` hold notice); optional inline action row.                 | Single semantic banner across all recovery, hardware fault, and reconciliation alerts.                                             |
| `PosQrCanvas` (`qr_canvas.dart`)                           | High-contrast vector QR renderer (`qr_flutter`) inside a `#FFFFFF` `20–24dp` quiet-zone container (`1px` `#E5E5EA` border)                           | Sizes: `220–240dp` (`03B` Dynamic QRIS with optional center shield badge), `168–180dp` (`04A` Digital Receipt URL or offline compressed JSON-LD payload); expired mask overlay when TTL reaches `00:00`.                                                                                                     | Forbid placeholder static PNG/SVG fake QR blocks in runtime screens.                                                               |
| `PosCountdownBadge` (`countdown_badge.dart`)               | Monotonic timer display driven strictly by `DualClock.monotonicMs` (`FIN-06`) with mandatory `FontFeature.tabularFigures()` (`TOK-04`)               | Variants: `pill` (`03B` `Expires in 04:42`, `04C` `TTL: 3h 42m left`) and `hero` (`01D` `04:59` / `00:30` lockout timer in `Alata` `#FF3B30`).                                                                                                                                                               | Forbid `DateTime.now()` countdown timers or non-tabular timer strings.                                                             |
| `PosDoubleEntryLedgerTable` (`ledger_table.dart`)          | Balanced DR/CR audit table using `Source Code Pro` (`monoSm`) and `PosCurrencyText`                                                                  | **Mandatory horizontal scroll protection:** always wrapped in `SingleChildScrollView(scrollDirection: Axis.horizontal)` with minimum column widths so `Seq`, `Account (DR -> CR)`, `Amount (IDR)`, `Status`, and `Cryptographic Hash` never clip (`TOK-08`); renders zero-delta balance verification footer. | Single ledger table reused across `06B` live viewer, `05C` transaction detail disclosure, and `02C` accounting mapping disclosure. |

### 2.2 Shared Overlay, Shell & Domain Composite Widgets

| Component                         | Path                                                                  | Mechanism & Responsive Behavior                                                                                                                                                                                                                     | Anti-Duplication Rule                                                                                                                                                         |
| --------------------------------- | --------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `PosModalSheet`                   | `lib/core/ui/overlays/pos_modal_sheet.dart`                           | Centered `#FFFFFF` dialog (`480–600dp` width, `20dp` radius, dimmed backdrop) on `>= 900dp`; adapts to `92%` max-height modal bottom sheet on `< 900dp`. Enforces `PopScope(canPop: !isBlocking)` and `barrierDismissible: !isBlocking` (`UI-03`).  | All modal overlays (`01B`, `01C`, `02B`, `02D`, `02G`, `02H`, `03C`, `04C`, `SupervisorElevationModal`, `TerminalLockModal`, `PrinterSwitchModal`) MUST wrap `PosModalSheet`. |
| `PosSlideOverDrawer`              | `lib/core/ui/overlays/pos_slide_over_drawer.dart`                     | Right-anchored full-height sheet (`440–480dp` width, `20dp` leading corner radius) on `>= 900dp`; adapts to a full-screen modal route push with top close/back bar on `< 900dp`.                                                                    | Reused by `02F` Held Orders Drawer and `05C` Transaction Detail Drawer.                                                                                                       |
| `PosAnchoredPopover`              | `lib/core/ui/overlays/pos_anchored_popover.dart`                      | Caret-anchored floating `#FFFFFF` card (`310–320dp` width, `16dp` radius, diffused shadow, outside-tap dismiss) on `>= 900dp`; adapts to a compact modal bottom sheet on `< 900dp` to prevent horizontal clipping.                                  | Reused by `02C` Calculation Details Popover and `02I` Cashier Session Popover.                                                                                                |
| `PosTopStatusBar`                 | `lib/core/ui/layout/pos_top_status_bar.dart`                          | Route-aware top bar implementing the 5 spatial variants (`preShift`, `activeRegister`, `paymentExecution`, `receiptPostAuth`, `supervisorConsole`, plus staging-only `chaosStagingGuard`).                                                          | Forbid per-screen hand-rolled `<header>` `AppBar` clones that drift on `SessionContext` or status pills.                                                                      |
| `PosResponsiveScaffold`           | `lib/core/ui/layout/pos_responsive_scaffold.dart`                     | Breakpoint-aware shell (`LayoutBuilder` at `900dp` threshold) enforcing `#F5F5F7` canvas, `SafeArea`, outer page margins, and split-pane vs. single-column + bottom-dock composition.                                                               | Base scaffold for all full-canvas routes (`01A`, `02A`, `03A..03E`, `04A..04B`, `05A..05D`, `06A..06B`).                                                                      |
| `ProductTile` / `CartPanel`       | `lib/features/register/presentation/widgets/`                         | `ProductTile` (`minHeight: 132dp`, icon badge + category code + title + `PosCurrencyText`); `CartPanel` (header + Held trigger + line items + `None`/`Member 10%` toggle + totals + `Hold Order` / `Split Payment` / `Charge`).                     | Reused identically between `1180x820` right pane and `390x844` cart bottom sheet.                                                                                             |
| `SagaStepper` / `PaymentHeroCard` | `lib/features/payment_execution/presentation/widgets/`                | `SagaStepper` renders multi-leg progress capsules (`Paid`, `Held`, `Authorizing`, `Releasing Hold...`, `Declined`); `PaymentHeroCard` (`540–560dp`, `24dp` radius) hosts EDC (`03A`), QRIS (`03B`), Saga Rollback (`03D`), and Cash Tender (`03E`). | Enforces single-flight cancel/back lock (`UI-03`) in one shared wrapper.                                                                                                      |

---

## 3. App Shell, Shared State & Responsive Contract

### 3.1 App Shell Variants & Shared Element Wiring

Cross-checking all 26 Stitch prototypes confirms that POS uses **five
route-specific top bar modes** rather than one uniform global bar. Every
interactive shell element is explicitly `Wired` to a single source of truth or
marked `Omit` so zero dead controls ship (`SEC-06`).

| Shell / Shared Element                                                                        | Status (`Wired` / `Omit`)         | State Source (Context / BLoC / Port)                                                                                                                | Cross-Route Behavior & Spatial Scope                                                                                                                                                                                                                                                                                                             |
| --------------------------------------------------------------------------------------------- | --------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Store, Branch, Register & Terminal Identity**                                               | `Wired`                           | `SessionContext` (`TerminalConfig` in Drift: `Kala Roastery`, `Branch #104`, `Reg 01`, `AGT-9942`)                                                  | Read-only header label on `01A..01D` (`Kala Roastery · #104` + `AGT-9942`) and `04A..04C` (`Terminal AGT-9942 · Cashier: <shortName>`). Interactive button on `02A..02I` (`Kala Roastery` + `Reg 01` + `Cashier: <shortName>`) opening `02I` Cashier Session Popover.                                                                            |
| **5-Tap Secret Staging Chaos Trigger**                                                        | `Wired` (Staging) / `Omit` (Prod) | Compile-time `ENABLE_CHAOS` flag in `lib/main_staging.dart` + monotonic 5-tap gesture detector (`2000ms` window)                                    | Tapping the `02A` register header title area 5 times in staging routes to `/chaos` (`06A`). Completely absent and tree-shaken from `lib/main_production.dart` (`SEC-01`).                                                                                                                                                                        |
| **`System Ready >` Integrity Pill**                                                           | `Wired`                           | `PreFlightIntegrityBloc` (`AttestationPort`, `DualClock`, `WalRepositoryPort`)                                                                      | Shown on `01A..01D` and `02A..02I` only. Green `System Ready >` when all 4 integrity checks pass; switches to amber/red `Clock Skew` or `Integrity Alert` when degraded. Tapping opens `01B` `TerminalHealthModal`.                                                                                                                              |
| **`EDC` Peripheral Status Pill**                                                              | `Wired`                           | `PeripheralHealthBloc` (`EdcDriverPort.connectionStream`)                                                                                           | Shown on `01A..01D` and `02A..02I` only. Displays green `EDC` when paired/ready, amber `EDC Reconnecting`, or red/muted `EDC Offline` (`02D`). Tapping opens `01B` `TerminalHealthModal` focused on peripherals with live `Run Quick Check` ping.                                                                                                |
| **`Printer` Peripheral Status Pill**                                                          | `Wired`                           | `PeripheralHealthBloc` (`ReceiptPrinterPort.statusStream`)                                                                                          | Shown on `01A..01D` and `02A..02I` only. Displays green `Printer` when `PAPER_OK`, or amber `Printer Fault` on `PAPER_OUT` / `LID_OPEN` / `LOW_BATTERY` / `BLUETOOTH_TIMEOUT`. Tapping opens `PrinterSwitchModal` / peripheral check. Never blocks checkout (`UI-04`).                                                                           |
| **`<N> Exception(s)` Counter Pill**                                                           | `Wired`                           | `ExceptionQueueBloc.openCount` (reactive Drift stream of `ExceptionEvent` rows where `status == open`)                                              | Shown **exclusively** on active register header (`02A..02I`), inside `02I` Cashier Popover (`Supervisor Console & EOD` badge), and on `05A..05D` Tab 1 (`Exceptions (<N>)`). Tapping on `02A` routes directly to `/supervisor?tab=exceptions` (`05A`). Hidden or neutral when `openCount == 0`; never shown on `01A`, `03A..03E`, or `04A..04C`. |
| **Payment Execution Guarded `← Back` & `Step X of Y`**                                        | `Wired`                           | `CheckoutSagaBloc` + `GoRouter` single-flight redirect guard                                                                                        | Shown on `03A..03E` only. Displays `Step <legIndex + 1> of <totalLegs>`. `← Back` cancels uncaptured intent (or triggers hold release) when safe, and is **hard-disabled** (`PopScope(canPop: false)`) during `READING_CHIP`, `AUTHORIZING`, `UNKNOWN_TIMEOUT`, and `COMPENSATING` (`UI-03`).                                                    |
| **Receipt Connectivity / Offline Queue Pill (`Online` / `Offline · <N> Queued`)**             | `Wired`                           | `OfflineQueueBloc` (`ConnectivityPort` + `OfflineQueueItem` active count)                                                                           | Shown on `04A..04C` top-right header (and surfaced as an interactive `Offline · <N> Queued` pill on `02A` whenever offline mode or queued items are active). Tapping opens `04C` `OfflineQueueModal`.                                                                                                                                            |
| **Supervisor Console Header (`← Register`, `Batch #<N> · Open\|Settled`, 3-Tab Switcher)**    | `Wired`                           | `ShiftSessionBloc` (`batchNumber`, `batchStatus`) + `GoRouter`                                                                                      | Shown on `05A..05D`. `← Register` returns to `/register` (`02A`). Right status pill dynamically reflects `Batch #<N> · Open` (green) or `Batch #<N> · Settled` (neutral). 3-tab `PosSegmentedControl` switches `05A` / `05B` / `05D`.                                                                                                            |
| **Chaos Staging Guard Banner (`← Register`, Warning Label, `staging_mock · MOCK_HAL_V2`)**    | `Wired` (Staging) / `Omit` (Prod) | Staging flavor constants + `GoRouter`                                                                                                               | Shown on `06A..06B` in `lib/main_staging.dart` only. Leading **`← Register`** button navigates back to `/register` (`02A`) (`TOK-08`). 100% omitted from `lib/main_production.dart` (`SEC-01`).                                                                                                                                                  |
| **Stitch Prototype Hidden `#payment-modal` (`Charge Order` stub) & `#pos-toast` Auto-Banner** | `Omit`                            | N/A (single-file HTML prototype scaffolding in `docs/design/stitch/pos_register_1/code.html` through `docs/design/stitch/pos_register_9/code.html`) | Omit duplicate prototype-only hidden DOM modals and static load toasts. Tapping `Charge Rp XX.XXX` opens canonical `02H` (`Choose Payment Method`); tapping status pills opens live diagnostic modals.                                                                                                                                           |

### 3.2 Canonical Shared Modals

1. **`TerminalHealthModal` (`01B`, ref:
   `docs/design/stitch/open_shift_2/screen.png`,
   `docs/design/stitch/open_shift_2/code.html`)**
   - **Triggers:** `System Ready >`, `EDC`, or `Printer` pills on `01A` and
     `02A`; `System & Peripheral Diagnostics` menu item in `02I` Cashier Session
     Popover.
   - **Shared Props & Behavior:** Live read-only diagnostic stream grouped into
     `CORE INTEGRITY CHECKS` (`Device Integrity`, `Hardware & SIM Binding`,
     `Server Clock Sync`, `Transaction Journal (WAL)`) and
     `HARDWARE PERIPHERALS` (`EDC Terminal`, `Receipt Printer`), attestation TTL
     footer, `Run Quick Check` refresh action, and `Done` close button.
2. **`SupervisorElevationModal`
   (`lib/core/ui/overlays/supervisor_elevation_modal.dart`)**
   - **Triggers:** Every mutating privileged action (`ADR-0004`):
     - `01C` Boot Recovery `Supervisor Exception Bypass` (unlocks after `15s`
       monotonic inquiry timeout; reason locked to `BOOT_RECOVERY_DEFERRED`).
     - `05A` Exception Desk resolutions (`Attach to #<order>`, `Auto-Refund`,
       `Retry Reversal`, `Void & Refund Cash`).
     - `05C` Pre-settlement `Void Transaction` (`batchStatus == OPEN`) and
       post-settlement `Issue Refund` (`batchStatus == SETTLED`).
     - `05D` EOD `Settle Batch & Close Shift` and non-zero variance sign-off
       (`EOD_VARIANCE_APPROVED`).
   - **Shared Props & Validation:** Accepts `title`, `actionSummary`,
     `allowedReasonCodes` (`List<StructuredReasonCode>`), optional
     `refundBounds` (`maxRefundableMinor` integer amount input defaulting to
     full `refundableRemainingMinor`, validated
     `0 < amount <= maxRefundableMinor`), and `requiresVelocityReauth`
     (`ERR_VELOCITY_SUSPICION` on `> 2` refunds/60m to same `cardTokenHash`).
     Validates 6-digit PIN against provisioned operators with
     `role == supervisor` and enforces the unified monotonic PIN lockout ladder
     (`DualClock.monotonicMs`).
3. **`TerminalLockModal`
   (`lib/features/boot_shift/presentation/modals/terminal_lock_modal.dart`)**
   - **Triggers:** `Lock Terminal / Switch Cashier` in `02I` Cashier Session
     Popover (or automatic session idle lock). Also shown on `01A` at start-up
     when a shift was left open by a restart, after `01C` has finished. Unlocking
     continues that shift and reloads its sales total and history from SQLite.
     Not shown while the device security or clock check is failing.
   - **Shared Props & Behavior:** Transitions `ShiftSession.status` to `LOCKED`
     (`PopScope(canPop: false)`) while preserving the open batch and all Held
     Orders (`02F`). Accepts either the active shift owner's 6-digit PIN to
     resume or a `Supervisor Takeover` toggle (validating a `supervisor` 6-digit
     PIN to reassign `ShiftSession.activeOperatorId` with an immutable audit
     event).
4. **`BarcodeAndQrScannerModal` (`02G`, ref:
   `docs/design/stitch/pos_register_7/screen.png`,
   `docs/design/stitch/pos_register_7/code.html`)**
   - **Triggers & Modes:**
     - `skuScan` (`02A` search field scanner button): Continuously scans 1D/2D
       SKU codes into `CartBloc`, displays inline green match banner
       (`<Item Name> · +1 Added`), and includes manual SKU input + `Add` and
       `Done Scanning`.
     - `operatorBadgeScan` (`01A` operator card QR button): Scans staff badge
       payload to select `Operator` on Shift Open.
     - `receiptLookupScan` (`05B` History search bar QR button): Scans receipt
       QR/barcode to filter Transaction History by Order ID / RRN.
     - `supervisorOverrideQr` (`01D` `Scan Supervisor Override QR`): Scans and
       cryptographically verifies a one-time signed emergency override token to
       clear Failure-8 `Hard Lockdown` (includes manual signed-token input in
       staging/headless tests).
5. **`OfflineQueueModal` (`04C`, ref:
   `docs/design/stitch/pos_register_16/screen.png`,
   `docs/design/stitch/pos_register_16/code.html`)**
   - **Triggers:** `Offline · <N> Queued` / `Online` top-bar pill on
     `04A`/`04B`, and offline queue pill on `02A`.
   - **Shared Props & Behavior:** Live progress meters for
     `Queued Transactions (<N> / 10 limit)` and
     `Offline Exposure Balance (Rp X / Rp 2.000.000)`, segmented filter
     (`All Queued (<N>)` vs. `Declined Replays (<M>)`), FIFO queue list with
     monotonic `TTL` countdown, and `Sync Now` action (enabled when network link
     is online).
6. **`PrinterSwitchModal`
   (`lib/features/receipt_offline/presentation/modals/printer_switch_modal.dart`)**
   - **Triggers:** `Switch Printer` CTA on `04B` Printer Fault card and
     `Printer` top-bar status pill.
   - **Shared Props & Behavior:** Lists discovered/configured ESC/POS printers
     from `ReceiptPrinterPort`, shows connection & paper state, allows selecting
     a fallback printer and triggering an immediate reprint (which increments
     `printCount` and prepends `*** DUPLICATE COPY / REPRINT ***` when
     `printCount >= 1`).

### 3.3 Responsive Rules

All screens and overlays MUST support two first-class form factors verified by
headless Alchemist goldens (`UI-01`, `UI-02`) with **zero `RenderFlex`
horizontal or vertical overflow**:

| Breakpoint / Target                                    | Viewport Dimensions                                     | Layout & Overlay Transformation Rules                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| ------------------------------------------------------ | ------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Landscape Countertop Tablet**                        | `width >= 900dp` (Golden lock: `1180x820` @ `dpr: 1.0`) | - **2-Column Split Grids:** `01A` (`42% / 58%`), `02A` & `02E` (`60%` 7-col workspace with **3-column** product grid / `40%` 5-col persistent `Current Order` cart card), `04A` & `04B` (`50% / 50%` above full-width sticky `Start New Sale` bar), `06A` & `06B` (`48%` scrollable fault list / `52%` sticky live inspector).<br>- **Overlays:** `PosModalSheet` renders as a centered `480–600dp` dialog (`20dp` radius); `PosSlideOverDrawer` (`02F`, `05C`) renders as a right-anchored `440–480dp` full-height drawer; `PosAnchoredPopover` (`02C`, `02I`) renders as a `320dp` caret-anchored floating popover.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| **Portrait Handheld Smart EDC** (PAX A920 / Sunmi V2s) | `width < 900dp` (Golden lock: `390x844` @ `dpr: 1.0`)   | - **Typography & Margins:** `displayLg` (`36sp`) scales down to `displayLgMobile` (`28sp`); page padding tightens from `20dp` to `16dp`; touch targets remain `>= 48dp` (`52dp+` primary CTAs).<br>- **`01A` / `01D`:** Single-column vertical scroll (compact header -> Operator & Opening Float card -> 6-digit PIN keypad or Lockout card -> sticky bottom `Open Shift` CTA).<br>- **`02A` / `02E`:** Single-column catalog (**2-column** product grid, horizontally scrollable category chips) or keypad above a **sticky `64dp` Bottom Cart Dock** (`<N> items · Rp XX.XXX` + `Review Cart` CTA) that opens `CartPanel` inside a `90%`-height modal bottom sheet.<br>- **`03A..03E`:** Full-width hero card (`16dp` side margins); `SagaStepper` stacks leg pills vertically into full-width capsules.<br>- **`04A..04B`:** Single-column scroll (`Payment Confirmed` card -> Printer status/fault card -> `Digital Receipt` card) above a pinned bottom `Start New Sale` bar.<br>- **`05A..05D`:** Full-width 3-tab control; `05B` table rows collapse into compact 2-line mobile list cards; `05D` summary cards stack into 1 column and the per-rail matrix scrolls horizontally.<br>- **`06A..06B`:** Compact two-line staging banner (keeping `← Register` visible), top pane toggle or stacked scrollable sections, sticky bottom reset footer, and `Axis.horizontal` scroll wrapper on `06B` ledger table.<br>- **Overlays:** `PosModalSheet` and `PosAnchoredPopover` present as bottom sheets; `PosSlideOverDrawer` (`02F`, `05C`) pushes as a full-screen route. |

---

## 4. Screen & Modal Parity Checklists

Every screen and overlay below anchors to its exact repo-relative Stitch
prototype (`screen.png` and `code.html`) or explicitly marks ADR-mandated flows
that have no standalone Stitch mockup.

### 4.1 Module 01: Terminal Boot, Attestation & Shift Open (`lib/features/boot_shift/`)

#### `01A` — Open Shift & Cashier PIN Authentication (ref: `docs/design/stitch/open_shift_1/screen.png`, `docs/design/stitch/open_shift_1/code.html`)

- **Layout:** `preShift` top bar (`Kala Roastery · #104` + `AGT-9942` badge on
  left; `System Ready >`, `EDC`, `Printer` pills on right) over a 2-column split
  (`1180x820`) or single-column stack (`390x844`). Left card: `Open Shift`
  header, Operator selector card, and `OPENING CASH FLOAT` inset box with preset
  chips. Right card: `Enter 6-Digit Passcode` label, `PosPinDots(length: 6)`,
  optional keypad shuffle toggle, `PosNumericKeypad(mode: pinCircular)`, and
  full-width `Open Shift` `PosPrimaryButton`.
- **Required Widgets & Interactions:**
  - Operator selector dropdown/sheet populated from seeded Drift `Operators`
    table + trailing QR badge scan button
    (`BarcodeAndQrScannerModal(mode: operatorBadgeScan)`).
  - Opening Cash Float displays the formatted amount (`PosCurrencyText`,
    default from `TerminalConfig.defaultFloatMinor`),
    quick-select chips (`Default` with the store float, `Prior Drop` reading prior closed
    shift drop or fallback default), and tap-to-edit custom float
    sheet.
  - `Open Shift` CTA stays disabled until: (1) all 4 Pre-Flight Integrity checks
    pass (`clockSkew <= 2.0s`, device attestation valid, WAL clean), (2) a valid
    6-digit PIN is entered, and (3) `openingFloatMinor >= 0`.
  - Fatal attestation failure (`Tampered/Rooted Device` or
    `Hardware/SIM Mismatch`) or `Server Clock Sync` drift `> 2.0s`
    replaces/locks the PIN pad with a blocking critical `PosCalloutBanner`
    (`Resync Server Clock` action on clock skew; defensive zeroization + fatal
    lockdown notice on root/SIM compromise).
- **Intentional Prototype Omissions / Replacements:**
  - Replace hardcoded `Jakarta Grand Central · #104` header string with
    `SessionContext` (`Kala Roastery · #104`, `AGT-9942`).
  - Omit the hidden `#toast` (`Shift opened`) static DOM element; valid Shift
    Open persists `ShiftSession(status: OPEN)` to SQLCipher WAL and navigates
    directly to `/register` (`02A`).

#### `01B` — Terminal Health & Pre-Flight Diagnostics Modal (ref: `docs/design/stitch/open_shift_2/screen.png`, `docs/design/stitch/open_shift_2/code.html`)

- **Layout:** Centered `460dp` `PosModalSheet` (`Terminal Health` title + `Done`
  button) containing two `PosSettingsGroup` sections (`CORE INTEGRITY CHECKS`
  and `HARDWARE PERIPHERALS`) and centered
  `Attestation token valid for <N> hours` caption.
- **Required Widgets & Interactions:**
  - Live rows for `Device Integrity` (`Verified` / `Security Violation`),
    `Hardware & SIM Binding` (`Matched` / `Mismatch`), `Server Clock Sync`
    (`Synced · ±0.2s` / `Skew Exceeds 2.0s`), `Transaction Journal (WAL)`
    (`Clean · 0 pending` / `<N> unresolved`), `EDC Terminal`
    (`PAX A920 (Connected)` / `Disconnected`), and `Receipt Printer`
    (`ESC/POS (Paper OK)` / fault code).
  - Dismisses cleanly on `Done` or backdrop tap.
- **Intentional Prototype Omissions / Replacements:**
  - Never expose raw Bluetooth MAC addresses, raw SQLite file offsets, or
    cryptographic key material in this modal.

#### `01C` — Boot Recovery Blocking Modal (`Unresolved Payment Found`) (ref: `docs/design/stitch/open_shift_3/screen.png`, `docs/design/stitch/open_shift_3/code.html`)

- **Layout:** Non-dismissible `PosModalSheet(isBlocking: true)`
  (`PopScope(canPop: false)`, `UI-03`) with amber warning header
  (`Unresolved Payment Found`), summary copy, 4-row `PosInsetContainer` metadata
  card (`Transaction Amount` via `PosCurrencyText`, `Timestamp`,
  `Internal Reference`, `Terminal ID`), live blue/green/amber inquiry status
  pill, primary `Acknowledge & Continue` CTA, and secondary
  `Supervisor Exception Bypass` link.
- **Required Widgets & Interactions:**
  - Automatically triggers on cold/warm boot whenever WAL scan finds any
    `PaymentLeg` in `IN_FLIGHT`, `UNKNOWN_TIMEOUT`, or `COMPENSATING`.
  - Dispatches idempotent status inquiry (`idempotencyKey` / `edcReference`) and
    auto-reverses (`REVERSED`) or confirms capture (`PAID`) while keeping
    `Acknowledge & Continue` disabled until terminal state commits to WAL.
  - **`15-Second` Monotonic Bypass Gate (`ADR-0004`):**
    `Supervisor Exception Bypass` is disabled/locked during the first
    `15,000 ms` (`DualClock.monotonicMs`) of network inquiry. If inquiry remains
    unresolved after `15s`, `Supervisor Exception Bypass` unlocks and invokes
    `SupervisorElevationModal` (`BOOT_RECOVERY_DEFERRED`), creating an open
    `ExceptionEvent` on `05A` and unlocking shift entry.
- **Intentional Prototype Omissions / Replacements:**
  - Override Stitch's immediately clickable-looking
    `Supervisor Exception Bypass` link during active `< 15s` inquiry; enforce
    the `15s` monotonic lock + Supervisor PIN elevation.

#### `01D` — PIN Cooldown, 5-Minute Lockout & Hard Lockdown Card (ref: `docs/design/stitch/open_shift_4/screen.png`, `docs/design/stitch/open_shift_4/code.html`)

- **Layout:** Replaces the right-pane PIN keypad on `01A` (and inside
  `SupervisorElevationModal` / `TerminalLockModal`) when the unified monotonic
  PIN lockout ladder activates: centered red `PosIconBadge(icon: lock)`,
  `Terminal Temporarily Locked` (or `Terminal Hard Lockdown` on Failure 8), hero
  `PosCountdownBadge` (`04:59`), helper caption, and bottom
  `Scan Supervisor Override QR` `PosSecondaryButton`.
- **Required Widgets & Interactions:**
  - Unified monotonic ladder (`ADR-0004`, `DualClock.monotonicMs`): Failures
    `1–3` show inline attempt warning beneath `PosPinDots`; Failure `4` runs a
    `30s` monotonic cooldown (`00:30`); Failures `5–7` run a `5-minute`
    monotonic lockout (`04:59`); Failure `8` enters permanent `Hard Lockdown`
    (no countdown expiry) cleared exclusively via `Scan Supervisor Override QR`
    (`BarcodeAndQrScannerModal(mode: supervisorOverrideQr)`).
- **Intentional Prototype Omissions / Replacements:**
  - Countdown never reads `DateTime.now()`; OS wall-clock tampering cannot
    shorten or clear lockout.

---

### 4.2 Module 02: POS Register & Split-Tender Cart (`lib/features/register/`)

#### `02A` — POS Register & Live Order Cart (ref: `docs/design/stitch/pos_register_1/screen.png`, `docs/design/stitch/pos_register_1/code.html`)

- **Layout:** `activeRegister` floating top bar over a `60% / 40%`
  (`7-col / 5-col`) split pane on `1180x820` (collapsing to 2-column catalog +
  sticky `64dp` Bottom Cart Dock + `90%` bottom sheet on `390x844`). Left pane:
  `PosSearchField` + `PosSegmentedControl` (`Catalog` / `Keypad`), horizontal
  category `PosFilterChip` bar (`All Items`, `Coffee & Tea`, `Pastries`,
  `Beans & Merch`), and 3-column `ProductTile` grid (9 seeded Kala Roastery
  SKUs). Right pane (`CartPanel`): `Current Order` header + `Held (<N>)` trigger
  pill + `#ORD-XXXX` mono label + trash `Clear Cart` button; scrollable
  line-item list with `PosQtyStepper` and `PosCurrencyText`; `Discount` row
  (`None` vs. `% Member 10%` `PosFilterChip`); financial summary (`Subtotal`,
  conditional `Member Discount (10%)`, the store tax label with `info` popover trigger,
  `Total` in `displayLg`); action dock (`Hold Order`, `Split Payment`, and
  primary `Charge Rp XX.XXX`).
- **Required Widgets & Interactions:**
  - Tapping any `ProductTile` increments or appends the SKU in `CartBloc` using
    pure `int64` arithmetic (`subtotalMinor`, `discountMinor`, `taxMinor` via
    Banker's Rounding).
  - Live category filtering and case-insensitive name/SKU search filter the
    product grid synchronously; empty search renders a calm empty state with
    `Clear Search` button.
  - Empty cart (`items.isEmpty`) renders an empty basket illustration
    (`Tap an item on the left to start an order`) and disables `Hold Order`,
    `Split Payment`, and `Charge`.
  - `Hold Order` parks the current non-empty draft cart (opening `02F` Held
    Orders Drawer or inline note prompt) and resets the active workspace;
    `Held (<N>)` badge updates live from Drift and opens `02F`.
  - `Split Payment` opens `02B` (`SplitTenderSheet`); `Charge Rp XX.XXX` opens
    `02H` (`ChoosePaymentMethodModal`).
- **Intentional Prototype Omissions / Replacements:**
  - Omit stock count badges on tiles while
    `TerminalConfig.inventoryTrackingEnabled == false` (`ADR-0001`).
  - Omit the duplicate hidden `#payment-modal` (`Charge Order`) and `#pos-toast`
    (`Ready`) from `pos_register_1/code.html`; route `Charge` exclusively to
    canonical `02H` (`pos_register_8`).

#### `02B` — Split-Tender Orchestrator Modal (Active Allocation) (ref: `docs/design/stitch/pos_register_2/screen.png`, `docs/design/stitch/pos_register_2/code.html`)

- **Layout:** Centered `520dp` `PosModalSheet` (`Split Payment` title + close
  button), `REMAINING TO ALLOCATE` `PosInsetContainer` (`displayLg`
  `PosCurrencyText` + `Order Total: Rp XX.XXX`), scrollable list of configured
  tender leg cards (rail icon badge, rail title, editable amount
  input, `Pending` / `Held` status pill, delete icon button),
  `ADD REMAINING TENDER` chip row (`+ Cash`, `+ QRIS`, `+ EDC Card`,
  `+ Loyalty Points`, plus optional `Split Evenly` Hare-Niemeyer helper), and
  primary `Lock & Pay Rp XX.XXX` CTA.
- **Required Widgets & Interactions:**
  - Adding a tender leg auto-populates its amount with the unallocated remainder
    (`> 0`). Editing a leg amount recalculates
    `remainingToAllocateMinor = order.totalMinor - SUM(legs.amountMinor)` in
    real time.
  - Adding or removing a `+ Cash` leg dynamically applies or clears the store's cash rounding step cash
    rounding (`cashRoundingMinor` in `[-25, +25]`, `ADR-0003`) and updates
    `Order Total` transparently.
  - `Lock & Pay Rp XX.XXX` is **strictly disabled** unless `legs.length >= 2`,
    every leg has `amountMinor > 0`, all selected rails are currently available,
    and `remainingToAllocateMinor == 0`.
  - Tapping `Lock & Pay` activates the single-flight lock (`750ms` debounce),
    commits `Order(locked)` + all `PaymentLeg(INITIATED, UUIDv7)` rows to
    SQLCipher WAL _before_ any external I/O (`DB-02`), reserves volatile holds
    (`Loyalty Points`), and navigates to Screen `03`.
- **Intentional Prototype Omissions / Replacements:**
  - When terminal connectivity is offline, `+ QRIS` and `+ Loyalty Points` chips
    are disabled with an inline offline tooltip/caption (`ADR-0003`).

#### `02C` — Tax, Rounding & Double-Entry Calculation Details Popover (ref: `docs/design/stitch/pos_register_3/screen.png`, `docs/design/stitch/pos_register_3/code.html`)

- **Layout:** `320dp` `PosAnchoredPopover` anchored to the the store tax label `info` icon
  button in `CartPanel` (bottom sheet on `390x844`). Header
  `Calculation Details`, monospace key-value rows (`Subtotal`,
  `Member Discount (10%)`, `Net Taxable Subtotal`, the store tax label,
  `Cash Rounding (50)`, `Merchant Surcharge: Rp 0`), and expandable
  `View Accounting Mapping` disclosure row.
- **Required Widgets & Interactions:**
  - Every numeric value renders via `PosCurrencyText` from live `CartBloc`
    totals (`cashRoundingMinor` shows `+Rp 0` until a Cash tender is selected;
    `Merchant Surcharge` is always `Rp 0` per `ADR-0003`).
  - Tapping `View Accounting Mapping` expands an inline preview of the canonical
    balanced CoA journal lines (`1010-CASH` / `1020-MERCHANT_CLEARING`,
    `4010-GROSS_SALES`, `2010-TAX_PAYABLE`, `5010-MDR_EXPENSE` internal note,
    `5020-ROUNDING_ADJ`).
- **Intentional Prototype Omissions / Replacements:**
  - Replace Stitch's
    `showToast('Accounting mapping: 4001 Sales · 2105 PPN Output')` with the
    inline canonical CoA disclosure (`4010-GROSS_SALES`, `2010-TAX_PAYABLE`,
    etc.).

#### `02D` — Split-Tender Orchestrator Modal (`EDC Offline` / Peripheral Unavailable Guard) (ref: `docs/design/stitch/pos_register_4/screen.png`, `docs/design/stitch/pos_register_4/code.html`)

- **Layout:** State variant of `02B` (`SplitTenderSheet`) when `EdcDriverPort`
  emits disconnected/unavailable while an EDC Card leg is present (top status
  bar simultaneously shows `EDC Offline`).
- **Required Widgets & Interactions:**
  - Marks affected `EDC Card` leg row muted with red `Terminal Unavailable`
    pill, renders an amber `PosCalloutBanner`
    (`EDC terminal disconnected. Reconnect Bluetooth terminal or select QRIS / Cash to proceed without delay.`),
    disables `+ EDC Card` addition, and **hard-disables** `Lock & Pay` until the
    EDC reconnects or the cashier replaces the EDC leg with an available rail.
- **Intentional Prototype Omissions / Replacements:**
  - Keep delete/remove enabled on the unavailable `EDC Card` leg row so the
    cashier can remove it and switch to `QRIS` or `Cash` immediately (fixing
    Stitch `pos_register_4` where the trash icon disappeared on the disabled
    row).

#### `02E` — POS Register: Custom Amount Keypad Mode (ref: `docs/design/stitch/pos_register_5/screen.png`, `docs/design/stitch/pos_register_5/code.html`)

- **Layout:** Left workspace mode of `02A` when `PosSegmentedControl` selects
  `Keypad`. Centered `460dp` `PosSurfaceCard` containing
  `Custom Item Amount` `PosInsetContainer` with live `displayLg`
  `PosCurrencyText`, item note `TextField`
  (`Item note (e.g., Custom Catering Fee, Extra Syrup)`), additive preset chips
  (`customAmountPresets` from the store settings),
  `PosNumericKeypad(mode: currencyGrid)` (`1..9`, `000` or `00` depending on the currency's decimals, `0`, backspace),
  `Clear` secondary button, and `Add Rp XX.XXX to Order` `PosPrimaryButton`.
- **Required Widgets & Interactions:**
  - Enforces max 9 digits (`<= Rp 999.999.999`), ignores leading `0` / `000`,
    adds preset chip amounts to current buffer, disables `Add to Order` when
    `amountMinor == 0`, and appends an `OrderLineItem` (`sku: CUSTOM`, custom
    note or fallback `Custom Item`) to `CartBloc` before resetting buffer to
    `0`.
- **Intentional Prototype Omissions / Replacements:** None; direct 1:1 Stitch
  parity.

#### `02F` — Held Orders Slide-Over Drawer (ref: `docs/design/stitch/pos_register_6/screen.png`, `docs/design/stitch/pos_register_6/code.html`)

- **Layout:** Right-anchored `460dp` `PosSlideOverDrawer` (full-screen route on
  `390x844`) with `Held Orders` title + live `PosCountBadge` + close button; top
  quick-park card (`Hold Current Order #ORD-XXXX (Rp XX.XXX)`, short note input,
  `Hold Now` `PosPrimaryButton` when active cart is non-empty);
  `PARKED ON THIS TERMINAL` list of held order cards (`#ORD-XXXX`, server
  timestamp, cashier note, `<N> items · Rp XX.XXX`, `Discard`
  `PosDestructiveButton(variant: textOnly)`, `Resume Order` `PosPrimaryButton`);
  bottom info notice.
- **Required Widgets & Interactions:**
  - Held orders persist in Drift SQLCipher (`OrderStatus.draft`,
    `isHeld: true`), surviving terminal lock (`02I`) and cashier handover
    (`ADR-0004`).
  - `Resume Order`: if current active cart is non-empty, parks or prompts to
    swap cleanly so zero active cart items are lost, then loads the selected
    held order back into `CartBloc`.
  - `Discard`: prompts inline confirmation (or immediate reversible
    undo/confirm) and marks the draft order `cancelled`, decrementing the live
    `Held (<N>)` count and clearing the EOD Held-Order closure block on `05D`.
- **Intentional Prototype Omissions / Replacements:**
  - Footer label binds register name dynamically from
    `SessionContext.registerLabel` (`Saved locally on Reg 01...`).

#### `02G` — Scan Item Barcode / QR Modal (ref: `docs/design/stitch/pos_register_7/screen.png`, `docs/design/stitch/pos_register_7/code.html`)

- **Layout:** Centered `480dp` `PosModalSheet` (`Scan Item Barcode` header +
  torch toggle + close button), dark `16:10` camera viewfinder frame
  (`mobile_scanner` in live runs, deterministic mock viewfinder in
  tests/goldens) with blue corner reticles and
  `Align 1D barcode or SKU QR inside frame` pill, conditional green
  `PosCalloutBanner` match card (`<Name>`, `<SKU> · Rp XX.XXX`, `+1 Added`
  badge), manual SKU/barcode text input + `Add` button, and full-width
  `Done Scanning` `PosPrimaryButton`.
- **Required Widgets & Interactions:**
  - Supports rapid multi-scan without closing the modal; unknown SKU renders an
    inline amber/red `SKU not found` banner without crashing or dismissing.
  - Also serves the parameterized modes documented in Section 3.2
    (`operatorBadgeScan`, `receiptLookupScan`, `supervisorOverrideQr`).
- **Intentional Prototype Omissions / Replacements:** None; direct 1:1 Stitch
  parity.

#### `02H` — Choose Payment Method Modal (Single-Tender Selector) (ref: `docs/design/stitch/pos_register_8/screen.png`, `docs/design/stitch/pos_register_8/code.html`)

- **Layout:** Centered `480dp` `PosModalSheet` (`Choose Payment Method` title +
  close button), `TOTAL DUE · ORDER #ORD-XXXX` `PosInsetContainer` with
  `displayLg` `PosCurrencyText`, three `68dp+` interactive tender option cards
  (`EDC Card` with live `PAX A920 Ready` / `Offline Mode` / `Disconnected`
  subtitle; `Dynamic QRIS / E-Wallet`; `Cash`), and bottom link
  `Split across multiple methods? Open Split Payment`.
- **Required Widgets & Interactions:**
  - Tapping `EDC Card` or `Dynamic QRIS / E-Wallet` executes `WAL-Before-I/O`
    (`Order(locked)` + single `PaymentLeg(INITIATED, UUIDv7)`) with `750ms`
    single-flight guard and routes to `03A` or `03B`.
  - Tapping `Cash` previews/applies the store's cash rounding step cash rounding and routes to `03E`
    (`CashTenderScreen`).
  - When offline (`ConnectivityPort.isOffline`): `Dynamic QRIS / E-Wallet` is
    disabled (`Requires internet connection`); `EDC Card` checks all 5 offline
    risk caps (`queuedCount < 10`, `amount <= ticket cap`,
    `exposure + amount <= exposure cap`, `2/hr` card velocity) and disables with
    explicit cap reason if breached (`ADR-0003`).
  - Bottom link swaps cleanly to `02B` (`SplitTenderSheet`).
- **Intentional Prototype Omissions / Replacements:** Canonical single-tender
  entry point replacing all inline `Charge Order` prototype stubs.

#### `02I` — Cashier Session & Navigation Popover (ref: `docs/design/stitch/pos_register_9/screen.png`, `docs/design/stitch/pos_register_9/code.html`)

- **Layout:** `310dp` `PosAnchoredPopover` anchored below the top-left
  store/cashier identity button on `02A` (bottom sheet on `390x844`). Header
  shows operator initials `PosIconBadge`, full name,
  `<Role> · Shift <Label> (since HH:mm)`, and `Opening Float: Rp XX.XXX`
  (`PosCurrencyText`), followed by action rows:
  1. `Lock Terminal / Switch Cashier` -> opens `TerminalLockModal`.
  2. `System & Peripheral Diagnostics` (trailing `Ready` / warning label) ->
     opens `01B` `TerminalHealthModal`.
  3. `Supervisor Console & EOD` (trailing live `ExceptionQueueBloc.openCount`
     amber `PosCountBadge`) -> routes to `/supervisor` (`05A`, accessible in
     read-only inspection mode to all operators per `ADR-0004`).
  4. `Chaos Fault Console (Staging)` (amber text/icon) -> **rendered ONLY when
     `ENABLE_CHAOS == true` in `lib/main_staging.dart`**; routes to `/chaos`
     (`06A`).
- **Intentional Prototype Omissions / Replacements:**
  - `Chaos Fault Console (Staging)` row MUST NOT exist in
    `lib/main_production.dart` (`SEC-01`).

---

### 4.3 Module 03: Payment Execution & Saga Recovery (`lib/features/payment_execution/`)

#### `03A` — Payment Execution: EDC Card Authorization & Saga Stepper (ref: `docs/design/stitch/pos_register_10/screen.png`, `docs/design/stitch/pos_register_10/code.html`)

- **Layout:** `paymentExecution` top bar (`← Back`, `Payment Execution`,
  `Step <k> of <N>`), optional horizontal/stacked `SagaStepper` above a centered
  `540dp` `PaymentHeroCard` (`24dp` radius): circular pulsing contactless/chip
  `PosIconBadge(size: 88)`, HAL status headline (`Waiting for Card`,
  `Reading Chip: Do Not Remove`, `Authorizing with Card Issuer`), subtitle,
  divider, leg amount in `displayLg` `PosCurrencyText` (`Total Order: Rp XX.XXX`
  sub-caption when split), `Cancel Transaction` `PosSecondaryButton`, and lock
  helper caption.
- **Required Widgets & Interactions:**
  - Streams real-time HAL frames from `EdcDriverPort`:
    - `WAITING_FOR_CARD`: `Cancel Transaction` and `← Back` are enabled
      (triggers hold release if Leg 2+).
    - `READING_CHIP` / `AUTHORIZING`: **Hard-disables** `Cancel Transaction`
      (`isLocked: true`, `Locked during card authorization`), `← Back`, and
      system back gesture (`PopScope(canPop: false)`, `UI-03`).
    - `CARD_REMOVED_EARLY` / `MULTI_CARD_COLLISION`: Renders inline amber
      `PosCalloutBanner`
      (`Card read interrupted. Present one card and hold steady.`) and resets
      peripheral read session using the **same** `idempotencyKey` (zero
      duplicate billing cycle).
    - `APPROVED`: Advances `PaymentLegFsm` to `PAID`, commits balanced
      double-entry journal lines (`1020-MERCHANT_CLEARING`, `4010-GROSS_SALES`,
      `2010-TAX_PAYABLE`, `5010-MDR_EXPENSE`), commits any prior `HELD` split
      legs, and routes to `04A` (or next split leg).
- **Intentional Prototype Omissions / Replacements:**
  - Replace em-dash in Stitch headline (`Reading Chip — Do Not Remove`) with
    colon (`Reading Chip: Do Not Remove`) to comply with `TOK-07`.

#### `03B` — Payment Execution: Dynamic QRIS / E-Wallet Canvas (ref: `docs/design/stitch/pos_register_11/screen.png`, `docs/design/stitch/pos_register_11/code.html`)

- **Layout:** `paymentExecution` top bar + `SagaStepper` (when multi-leg) over
  centered `540dp` `PaymentHeroCard`: top row with `QRIS` badge on left and
  `Expires in 04:42` `PosCountdownBadge` on right; centered `240dp`
  `PosQrCanvas` with center shield emblem; `displayLg` `PosCurrencyText`;
  `Scan with any QRIS or e-wallet app` subtitle + supported rail pills (`GoPay`,
  `OVO`, `ShopeePay`, `BCA`, `DANA`); `Check Payment Status` `PosPrimaryButton`
  (with `5s` debounce throttle); and `Cancel` text/secondary CTA.
- **Required Widgets & Interactions:**
  - `PosCountdownBadge` counts down a **`5-minute` (`300,000 ms`) monotonic
    TTL** via `DualClock.monotonicMs` (`ADR-0004`, `FIN-06`).
  - At `00:00`, transitions leg to terminal `EXPIRED`, masks QR canvas with
    `QRIS Expired` state + `Generate New QR` / `Return to Cart` options, and
    keeps a **`60-second` post-expiry late-webhook grace listener** active
    (`ADR-0004`). Any late `PAID` webhook arriving after `EXPIRED` never mutates
    the expired leg — it inserts `ExceptionEvent(type: lateQris, status: open)`
    and surfaces an alert routing to `05A`.
- **Intentional Prototype Omissions / Replacements:** None; direct 1:1 Stitch
  parity.

#### `03C` — Payment Execution: `UNKNOWN_TIMEOUT` Blocking Recovery Modal (ref: `docs/design/stitch/pos_register_12/screen.png`, `docs/design/stitch/pos_register_12/code.html`)

- **Layout:** Non-dismissible `PosModalSheet(isBlocking: true)`
  (`PopScope(canPop: false)`, `UI-03`) over dimmed `03A`/`03B`: amber warning
  header (`Payment Status Unknown`), prominent amber pill
  (`Do NOT charge the customer again.`), explanation copy, determinate progress
  bar + live attempt status
  (`Checking gateway status · Attempt 2 of 5 (retrying in 4s)`), inset reference
  strip (`Order Ref`, `Method`, `Amount` via `PosCurrencyText`), and
  `Force Reversal Inquiry` `PosSecondaryButton(isLocked: true)` with unlock
  caption.
- **Required Widgets & Interactions:**
  - Driven by deterministic monotonic exponential backoff inquiry
    (`2s, 4s, 8s, 16s`, reusing the original `idempotencyKey`).
  - All re-charge / back controls are locked. If inquiry confirms capture ->
    transitions `UNKNOWN_TIMEOUT -> PAID` and routes to `04A`. If inquiry
    confirms uncaptured/declined -> transitions `UNKNOWN_TIMEOUT -> FAILED` and
    returns safely to tender selection.
  - `Force Reversal Inquiry` unlocks **only** after all automatic backoff
    attempts exhaust without definitive confirmation, dispatching an idempotent
    reversal (`COMPENSATING -> REVERSED` or logging
    `ExceptionEvent(pendingAutoReversal)` if network remains unreachable).
- **Intentional Prototype Omissions / Replacements:** None; direct 1:1 Stitch
  parity.

#### `03D` — Payment Execution: Split-Tender Leg 2 Decline & Automatic Saga Compensation (ref: `docs/design/stitch/pos_register_13/screen.png`, `docs/design/stitch/pos_register_13/code.html`)

- **Layout:** `paymentExecution` top bar + `SagaStepper`
  (`Leg 1 · Releasing Hold...` amber + `Leg 2 · Declined` red) over centered
  `540dp` `PaymentHeroCard`: circular red `credit_card_off` `PosIconBadge`,
  headline `Card Declined: Reversing Leg 1 Automatically`, decline reason
  subtitle, refund/release amount in `displayLg` `PosCurrencyText`, 3-row inset
  progress checklist (`Leg 2: EDC Card Voided`,
  `Leg 1: Releasing/Refunding Rp XX.XXX...`,
  `Restore order & return to tender selection`), and `Return to Cart` button.
- **Required Widgets & Interactions:**
  - Executes **immediate automatic compensating rollback**
    (`HELD -> COMPENSATING -> REVERSED`, posting balanced
    `2020-UNSETTLED_HOLD -> 1030-WALLET_ESCROW` or reversal entries) with zero
    manual hold-retention grace window (`ADR-0004`).
  - `Return to Cart` stays disabled while compensation is in flight
    (`PopScope(canPop: false)`) and enables automatically (`PosPrimaryButton`)
    once rollback ack commits to WAL (or routes to Exception banner if rollback
    fails -> `ExceptionEvent(stuckCompensation)`).
- **Intentional Prototype Omissions / Replacements:**
  - Replace em-dash in Stitch headline
    (`Card Declined — Reversing Leg 1 Automatically`) with colon
    (`Card Declined: Reversing Leg 1 Automatically`) (`TOK-07`), and omit
    inventory hold wording when `inventoryTrackingEnabled == false`
    (`Restore cart & return to tender selection`).

#### `03E` — Payment Execution: Cash Tender & Rounding Calculator (Unmocked in Stitch; required by `02H`, `02B`, `ADR-0002`, `ADR-0003`)

- **Layout:** Uses the identical `paymentExecution` top bar + optional
  `SagaStepper` + centered `540dp` `PaymentHeroCard` (`24dp` radius) geometry
  from `03A`/`03B`:
  - Top row: `Cash Tender` pill badge + `Cash Rounding (Rp 50): +Rp 14` (or
    `-Rp 14` / `Rp 0`) subtle pill.
  - Due callout: `Cash Payable` in `displayLg` `PosCurrencyText` (rounded to
    nearest the store's cash rounding step half-to-even).
  - Quick tender chips: `Exact (Rp XX.XXX)`, next nearest bank denominations
    (e.g., `Rp 170.000`, `Rp 200.000`, `Rp 250.000`), and compact
    `PosNumericKeypad(mode: currencyGrid)` / tendered display.
  - Live `Cash Tendered` and highlighted `Change Due`
    (`cashTenderedMinor - cashPayableMinor`) row in `PosInsetContainer`.
  - Primary CTA: `Complete Cash Payment` (`PosPrimaryButton`, enabled iff
    `cashTenderedMinor >= cashPayableMinor`) + `Cancel` secondary CTA.
- **Required Widgets & Interactions:**
  - Commits `PaymentLeg(PAID)` with `cashTenderedMinor` and `cashChangeMinor`,
    posts balanced journal lines to `1010-CASH`, `4010-GROSS_SALES`,
    `2010-TAX_PAYABLE`, and `5020-ROUNDING_ADJ` (when `cashRoundingMinor != 0`),
    and routes to `04A`.

---

### 4.4 Module 04: Receipt, Printer Recovery & Offline Queue (`lib/features/receipt_offline/`)

#### `04A` — Receipt Confirmed & Digital Receipt Dispatch (Nominal Printer OK) (ref: `docs/design/stitch/pos_register_14/screen.png`, `docs/design/stitch/pos_register_14/code.html`)

- **Layout:** `receiptPostAuth` top bar
  (`Terminal AGT-9942 · Cashier: <shortName>` on left; interactive `Online` or
  `Offline · <N> Queued` `PosStatusPill` on right) over a `50% / 50%` 2-column
  grid (`1180x820`) or single-column stack (`390x844`), anchored above a pinned
  full-width bottom bar containing `Start New Sale` (`PosPrimaryButton`, `56dp`
  height).
  - Left column: Soft-green `#ECFDF5` `Payment Confirmed` hero card (green
    checkmark circle, `Payment Confirmed`, `displayLg` `PosCurrencyText`, 2x2
    metadata grid: `METHOD` with masked PAN `•••• 8821` or Cash/QRIS,
    `APPROVAL`, `ORDER` `#ORD-XXXX`, `TIMESTAMP`) + white Printer status card
    (`Receipt Printed` with green check + `Reprint` `PosSecondaryButton`).
  - Right column: White `Digital Receipt` card
    (`Customer scans for instant receipt`, `180dp` `PosQrCanvas`,
    `PosSegmentedControl` for `WhatsApp` / `SMS` / `Email`, contact input field
    with `+62` / email formatting, and `Send` `PosPrimaryButton`).
- **Required Widgets & Interactions:**
  - On screen entry, increments `PaymentLeg.printCount` in WAL (`0 -> 1`) prior
    to dispatching initial ESC/POS payload to `ReceiptPrinterPort`. Tapping
    `Reprint` increments `printCount` (`>= 2`) and injects
    `*** DUPLICATE COPY / REPRINT ***` header (`docs/domain-model.md` §3.3).
  - When offline, `PosQrCanvas` encodes a self-contained compressed offline
    receipt payload and WhatsApp/SMS/Email dispatch displays an inline
    `Queued for delivery when online` notice.
  - `Start New Sale` resets active cart workspace and navigates cleanly to
    `/register` (`02A`).
- **Intentional Prototype Omissions / Replacements:**
  - Cashier name in top bar binds to `SessionContext.activeOperator.shortName`
    instead of hardcoded `Sarah K.`.

#### `04B` — Receipt Confirmed: Post-Approval Printer Fault & Decoupled Recovery (ref: `docs/design/stitch/pos_register_15/screen.png`, `docs/design/stitch/pos_register_15/code.html`)

- **Layout:** Identical to `04A`, except the lower-left Printer card morphs into
  an amber `PosCalloutBanner` (`Printer Paper Out` / `Printer Lid Open` /
  `Printer Low Battery` / `Printer Disconnected`, reassurance copy
  `Payment is safely captured. Replace thermal roll or issue digital receipt via the right panel.`,
  and 3 recovery actions: `Retry Print`, `Switch Printer`, `Queue for Later`).
- **Required Widgets & Interactions:**
  - **Non-Negotiable Printer Decoupling (`UI-04`):** `Start New Sale` at the
    bottom of the screen MUST remain **100% enabled and clickable** across every
    `ReceiptPrinterPort` error (`PAPER_OUT`, `LID_OPEN`, `LOW_BATTERY`,
    `BLUETOOTH_TIMEOUT`). Printer faults never roll back or block a `PAID`
    transaction.
  - `Retry Print` re-transmits ESC/POS bytes with
    `*** DUPLICATE COPY / REPRINT ***`; `Switch Printer` opens
    `PrinterSwitchModal`; `Queue for Later` flags the receipt as
    `pendingReprint` in Drift and collapses the warning into a calm
    `Queued for Reprint` pill.
- **Intentional Prototype Omissions / Replacements:**
  - Replace Stitch's `#1D1D1F` black fill on `Retry Print` with standard
    token-compliant `PosPrimaryButton` / high-contrast `PosSecondaryButton`
    (`TOK-01`).

#### `04C` — Offline Payment Queue & Exposure Manager Modal (ref: `docs/design/stitch/pos_register_16/screen.png`, `docs/design/stitch/pos_register_16/code.html`)

- **Layout:** Centered `580dp` `PosModalSheet` (bottom sheet on `390x844`) with
  header (`Offline Payment Queue`, `Sync Now` `PosPrimaryButton`, close button),
  2-column KPI meter cards (`Queued Transactions: <N> / 10 limit` and
  `Offline Exposure Balance: Rp X / Rp 2.000.000` with progress bars), 2-segment
  `PosSegmentedControl` (`All Queued (<N>)` | `Declined Replays (<M>)`), and
  scrollable FIFO queue list (`Order #ORD-XXXX`, timestamp + masked card, live
  monotonic `TTL: Xh Ym left`, `PosCurrencyText`, status pill: `Queued`,
  `Syncing`, `Settled`, `Declined on Replay`, `Expired`).
- **Required Widgets & Interactions:**
  - Meters and caps bind strictly to `pos_invariants.dart` (`10` max txns,
    the store's exposure cap aggregate cap, the store's single-ticket cap, `4h` monotonic
    TTL).
  - `Sync Now` triggers strict FIFO replay using original `idempotencyKey` when
    online (disabled when offline); any host rejection moves item to
    `Declined Replays` and creates an open
    `ExceptionEvent(declinedOfflineReplay)` visible on `05A`.
- **Intentional Prototype Omissions / Replacements:** None; direct 1:1 Stitch
  parity.

---

### 4.5 Module 05: Supervisor Console, Void/Refund & EOD Reconciliation (`lib/features/supervisor_console/`)

> **Prototype File-Number Note:** In `docs/design/stitch/`, `pos_register_19`
> corresponds to **`05D` End-of-Day Tab 3**, while `pos_register_20` corresponds
> to **`05C` Transaction Detail & Refund Drawer** layered over Tab 2
> (`pos_register_18`).

#### `05A` — Supervisor Console Tab 1: Operational Exception Desk (ref: `docs/design/stitch/pos_register_17/screen.png`, `docs/design/stitch/pos_register_17/code.html`)

- **Layout:** `supervisorConsole` top bar (`← Register`, `Supervisor Console`,
  `Batch #<N> · Open|Settled` pill) + centered 3-tab `PosSegmentedControl`
  (`Exceptions (<N>)`, `History & Reversals`, `End of Day`),
  `PENDING OPERATIONAL EXCEPTIONS` section header, and vertical stack of
  reactive exception cards (`PosSurfaceCard` with semantic type/delta pill on
  top-left, timestamp top-right, `headlineLg` `PosCurrencyText` on left,
  Order/RRN/Operator metadata on right, plain-English anomaly explanation, and
  right-aligned action buttons).
- **Required Widgets & Interactions:**
  - Accessible in **read-only inspection mode** to any authenticated cashier;
    clicking any resolution CTA invokes **`SupervisorElevationModal`** (6-digit
    Supervisor PIN + `StructuredReasonCode`, `ADR-0004`).
  - Supports all 5 `ExceptionEvent.type` variants (`lateQris`,
    `pendingAutoReversal`, `declinedOfflineReplay`, `stuckCompensation`,
    `eodMismatch`):
    - `lateQris`: Renders `Auto-Refund`
      (`PosDestructiveButton(variant: outlined)`) and `Attach to #<order>`
      (`PosPrimaryButton`). **`Attach to #<order>` MUST be disabled** whenever
      target `Order.status` already has `PAID`/`SETTLED` legs (preventing
      double-payment attachment; only `Auto-Refund` remains enabled,
      `docs/domain-model.md` §2.1).
    - `pendingAutoReversal`: `Retry Reversal` dispatches idempotent reversal
      inquiry/command.
    - `stuckCompensation` / `declinedOfflineReplay` / `eodMismatch`: Contextual
      `Void & Refund` or `Acknowledge & Reconcile` actions writing balanced
      ledger adjustments and transitioning `ExceptionEvent.status` to
      `resolved`/`attached`/`refunded`.
  - When `openCount == 0`, renders a calm green
    `All Operational Exceptions Resolved` empty-state card.
- **Intentional Prototype Omissions / Replacements:** None; direct 1:1 Stitch
  parity with RBAC elevation wired.

#### `05B` — Supervisor Console Tab 2: Transaction History & Filter Table (ref: `docs/design/stitch/pos_register_18/screen.png`, `docs/design/stitch/pos_register_18/code.html`)

- **Layout:** `supervisorConsole` top bar + 3-tab switcher
  (`History & Reversals` active), toolbar row with `PosSearchField`
  (`Search Order ID, RRN, Auth Code, or Card •••• 1234` + QR scan button) and
  horizontal `PosFilterChip(activeStyle: highContrastInk)` group (`All`,
  `Unsettled`, `Settled`, `Partially Refunded`, `Voided`), white
  `PosSurfaceCard` table (`ORDER ID & TIME`, `PAYMENT METHOD`, `AMOUNT`,
  `BATCH STATE`, `DETAIL ACTION` chevron) on `>= 900dp` (collapsing to 2-line
  tappable cards on `390x844`), and `Showing <K> of <N> shift transactions`
  footer.
- **Required Widgets & Interactions:**
  - Live query/filter over local Drift `Orders` + `PaymentLegs` by receipt
    number, RRN, approval code, masked PAN last-4, and batch/order status.
  - Tapping any row opens `05C` (`TransactionDetailDrawer`).
- **Intentional Prototype Omissions / Replacements:** None; direct 1:1 Stitch
  parity.

#### `05C` — Supervisor Console: Transaction Detail & Void/Refund Slide-Over Drawer (ref: `docs/design/stitch/pos_register_20/screen.png`, `docs/design/stitch/pos_register_20/code.html`)

- **Layout:** Right-anchored `480dp` `PosSlideOverDrawer` (full-screen push on
  `390x844`): header with close button, `Order #<ID> Details`, and `Open Batch`
  / `Settled` / `Voided` `PosStatusPill`; hero `PosCurrencyText` + timestamp &
  operator subtitle; `PosSettingsGroup` metadata rows (`Card Scheme` / `Rail`,
  `Masked PAN`, `Retrieval Ref No (RRN)`, `Authorization Code`, `Terminal TID`);
  3-column `PosInsetContainer` refund strip (`Original`, `Refunded`, `Available`
  = `refundableRemainingMinor`); collapsible
  `Double-Entry Verification (Balanced)` disclosure
  (`PosDoubleEntryLedgerTable` + `In Balance (Rp 0 Delta) · Hash: ...`); and
  sticky bottom destructive CTA + batch rule helper caption.
- **Required Widgets & Interactions:**
  - **Strict Void vs. Refund Mutual Exclusion (`FIN-07`, `ADR-0003`,
    `ADR-0004`):**
    - When `shift.batchStatus == OPEN` and order is `paid`: renders
      **`Void Transaction`** (`PAID -> REVERSED`, zero MDR penalty, full mirror
      DR/CR reversal).
    - When `shift.batchStatus == SETTLED` and `refundableRemainingMinor > 0`:
      renders **`Issue Refund (Up to Rp XX.XXX)`** (opens
      `SupervisorElevationModal` with integer partial/full refund amount editor
      `1 <= amount <= refundableRemainingMinor`, OCC `version` guard, and
      `> 2`/60m same-card velocity check).
    - When `voided` or `refundableRemainingMinor == 0`: CTA is disabled
      (`Fully Reversed / Refunded`).
    - **Never** render `Void Transaction` and `Issue Refund` simultaneously.
- **Intentional Prototype Omissions / Replacements:**
  - Replace Stitch's `DR 1010-01 Merchant Checking` / `DR 5010-02` /
    `CR 4010-01` strings with canonical CoA codes (`1020-MERCHANT_CLEARING`,
    `5010-MDR_EXPENSE`, `4010-GROSS_SALES`, `2010-TAX_PAYABLE`,
    `5020-ROUNDING_ADJ`).

#### `05D` — Supervisor Console Tab 3: End-of-Day Batch & Per-Rail 3-Way Reconciliation (ref: `docs/design/stitch/pos_register_19/screen.png`, `docs/design/stitch/pos_register_19/code.html`)

- **Layout:** `supervisorConsole` top bar + 3-tab switcher (`End of Day`
  active), `SHIFT SETTLEMENT & 3-WAY RECONCILIATION` section header, 3 top
  summary cards (`Local Register (WAL)`, `EDC Terminal Batch`,
  `Acquirer Settlement`), **per-rail 3-way breakdown card/table** (`Card`,
  `Dynamic QRIS / E-Wallet`, `Cash`), semantic reconciliation status
  `PosCalloutBanner` (green `3-Way Match Verified · Rp 0 Net Variance` or
  red/amber discrepancy alert with expandable missing-RRN diff rows),
  `Cash Drawer Verification` card (`Expected Cash (System)` =
  `openingFloatMinor + netCashSalesMinor`, editable `Actual Counted Cash` IDR
  integer field, live `Drawer Discrepancy`), and full-width
  `Settle Batch #<N> & Close Shift` `PosPrimaryButton`.
- **Required Widgets & Interactions:**
  - **Truthful Per-Rail Accounting (`ADR-0003`):**
    - `Card` row compares `Local WAL` vs. `EDC Batch` vs. `Acquirer Settlement`.
    - `Dynamic QRIS / E-Wallet` row compares `Local WAL` vs.
      `Acquirer Settlement` (`EDC Batch` displays `N/A`).
    - `Cash` row compares `Local WAL` vs. `Actual Counted Cash` (`EDC Batch` and
      `Acquirer` display `N/A`).
    - Top 3 summary cards reflect the exact aggregate of each source (never
      copying Cash/QRIS totals into `EDC Terminal Batch`).
  - **Hard Shift-Closure Gates (`ADR-0003`, `ADR-0004`):**
    - If `ExceptionQueueBloc.openCount > 0`: renders blocking critical banner
      (`Resolve <N> open operational exceptions in Tab 1 before closing shift`)
      with quick-jump button to Tab 1, and **hard-disables**
      `Settle Batch & Close Shift`.
    - If `HeldOrders.count > 0`: renders blocking warning banner
      (`Resume or discard <N> held orders on Register before closing shift`) and
      **hard-disables** `Settle Batch & Close Shift`.
    - If rail variance `== 0` and cash drawer variance `== 0`: tapping
      `Settle Batch & Close Shift` prompts `SupervisorElevationModal`
      (Supervisor PIN), settles open `PAID -> SETTLED` legs, writes
      `EodReconciliation` + SHA-256 `auditPackHash`, executes
      `PRAGMA wal_checkpoint(TRUNCATE)`, closes `ShiftSession`, and returns to
      `01A` (`Open Shift`).
    - If rail or cash drawer variance `!= 0` (with 0 open exceptions and 0 held
      orders): requires `SupervisorElevationModal` with explicit
      `EOD_VARIANCE_APPROVED` reason code.
- **Intentional Prototype Omissions / Replacements:**
  - Corrects Stitch `pos_register_19`'s mathematical contradiction
    (`84 txns / Rp 12.450.000` duplicated across WAL, EDC, and Acquirer while
    `Exceptions (3)` remained open).

---

### 4.6 Module 06: Staging Chaos Fault-Injector & Live Audit Console (`lib/features/chaos_console/`)

> **Compile-Time Isolation Invariant (`SEC-01`):** `06A` and `06B` exist
> **exclusively** in `lib/main_staging.dart`
> (`--dart-define=ENABLE_CHAOS=true`). `lib/main_production.dart` MUST have zero
> direct or transitive imports of `lib/features/chaos_console/`.

#### `06A` — Staging Chaos Cockpit: 15-Fault Injector & Live FSM Telemetry Stream (ref: `docs/design/stitch/pos_register_21/screen.png`, `docs/design/stitch/pos_register_21/code.html`)

- **Layout:** **Strict Light Mode (`TOK-08`):** Amber staging guard top banner
  (`← Register` back button on left, warning icon +
  `STAGING / CHAOS MODE ONLY · DISABLED IN PRODUCTION`, right build badge
  `staging_mock · MOCK_HAL_V2`), 2-column workspace (`48%` scrollable fault
  toggle groups on left; `52%` sticky `#FFFFFF` inspector card on right with
  `FSM Stream` / `Double-Entry Ledger` `PosSegmentedControl` and
  `LIVE TAIL (100ms)` green indicator), and sticky bottom `#FFFFFF` control bar
  (`<N> Faults Active (...)` amber pill on left; `Clear All Faults`
  `PosSecondaryButton` and `Reset Sandbox DB`
  `PosDestructiveButton(variant: tonal)` on right).
- **Required Widgets & Interactions:**
  - **All 15 Runtime-Injectable Fault Toggles (`ADR-0004`):**
    - `NETWORK & API` (4): `Charge Timeout (Unknown Outcome)`,
      `Duplicate Retry Race`, `Out-of-Order PENDING after PAID`,
      `Late QRIS Webhook (+15s)`.
    - `HARDWARE (SIMULATED HAL)` (4): `Early Chip Pull`, `Multi-Card NFC Clash`,
      `Jam Printer Post-Approval`, `Kill App Before EDC Ack` (wired via
      `ProcessLifecyclePort`: real exit in interactive staging, deterministic
      cold-restart to `01C` in test harnesses).
    - `LEDGER, CONCURRENCY & SECURITY` (7): `Concurrent Wallet Spend Race`,
      `Split-Tender Leg 2 Decline`, `EOD Batch Mismatch`, `Clock Skew (+2h)`,
      `Rooted / SIM Swap Signal`, `Mid-Flight KYC Freeze`,
      `Forced App Update Mid-Payment`.
  - `Clear All Faults` disarms all 15 toggles immediately; `Reset Sandbox DB`
    prompts confirmation, clears fault latches, resets SQLCipher sandbox tables
    back to clean Kala Roastery seed state, and resets simulated HAL state
    machines.
- **Intentional Prototype Omissions / Replacements:**
  - Injects the missing **`← Register`** button in the top staging banner
    (`TOK-08`), replaces the em-dash in the banner text with `·` (`TOK-07`), and
    expands Stitch's 12 toggles to the canonical 15 inside a scrollable left
    column so `1180x820` and `390x844` never overflow.

#### `06B` — Staging Chaos Cockpit: Double-Entry Ledger Live Viewer (ref: `docs/design/stitch/pos_register_22/screen.png`, `docs/design/stitch/pos_register_22/code.html`)

- **Layout:** Same light-mode staging guard banner (`← Register`), left
  15-toggle fault list, and sticky bottom reset bar as `06A`, with the right
  inspector card switched to the `Double-Entry Ledger` segment (`LEDGER_HEAD`
  sequence counter top-right, `PosDoubleEntryLedgerTable` in center, and green
  `WAL Verified: Zero Unbalanced Journals (Rp 0 Net Delta)` footer).
- **Required Widgets & Interactions:**
  - Streams live `LedgerEntry` rows from Drift SQLCipher with columns `Seq`,
    `Account (DR -> CR)` (or paired `Account` + `DR` / `CR`), `Amount`
    (`PosCurrencyText` in the store currency), `Status` (`COMMITTED`, `HELD`,
    `REVERSED`), and `Cryptographic Hash` (`sha256` prefix/suffix).
  - **Mandatory Horizontal Scroll Wrapper (`TOK-08`):**
    `PosDoubleEntryLedgerTable` is wrapped in
    `SingleChildScrollView(scrollDirection: Axis.horizontal)` so
    `"Cryptographic Hash"` and hash digests never clip on either `1180x820` or
    `390x844`.
  - Verifies `SUM(debitMinor) == SUM(creditMinor)` live across all persisted
    rows; displays a critical red alert banner if net delta ever diverges from
    `Rp 0`.
- **Intentional Prototype Omissions / Replacements:**
  - **Hard Override (`ADR-0002`, `TOK-07`, `FIN-01`):** Replace all USD amounts
    in `pos_register_22` (`$48.50`, `$1.45`, `$12.00`) with the store currency via
    `PosCurrencyText` (`Rp XX.XXX`) and canonical CoA identifiers
    (`1020-MERCHANT_CLEARING`, `4010-GROSS_SALES`, `2010-TAX_PAYABLE`, etc.).

---

## 5. Enduring UI & Integration Invariants

Every capability specification, ticket batch, implementation PR, and
verification run MUST uphold these enduring invariants:

1. **Foundation-First Delivery:** `lib/core/theme/tokens.dart`,
   `lib/core/theme/theme.dart`, all 21 atomic primitives in
   `lib/core/ui/primitives/`, and the shared shells/overlays (`PosModalSheet`,
   `PosSlideOverDrawer`, `PosAnchoredPopover`, `PosTopStatusBar`,
   `PosResponsiveScaffold`) MUST land and pass `--aspect=design-tokens` before
   feature screens consume them. Feature views MUST NEVER hand-roll duplicate
   buttons, cards, badges, keypads, currency formatters, or raw
   `TextStyle(fontSize: ...)` / `Color(0x...)` / `BorderRadius.circular(...)`
   literals (`TOK-01..06`, `ARCH-03`).
2. **End-to-End State & Preference Wiring:** Every persisted configuration,
   session field, and runtime toggle MUST wire into every consuming screen and
   modal end-to-end:
   - `SessionContext` (`TerminalConfig` + `ShiftSession` + active `Operator`)
     drives every top bar, popover, receipt record, and audit trail.
   - `ExceptionQueueBloc.openCount` drives the `02A` top-bar exception pill, the
     `02I` popover badge, the `05A` tab counter, and the `05D` shift-closure
     gate simultaneously.
   - `CartBloc` held-order records (`02F`) survive terminal lock (`02I`) and
     gate shift closure (`05D`).
   - Chaos fault toggles armed on `06A`/`06B` actively intercept
     `SimulatedHalEdcAdapter`, `SimulatedEscPosPrinterAdapter`,
     `SandboxPaymentGatewayAdapter`, `DualClock`, and `AttestationPort` across
     Screens `01–05`.
3. **Zero Dead Controls & Single-Flight Safety:** Every interactive button,
   pill, chip, switch, row, and popover item MUST dispatch a live BLoC event or
   `GoRouter` navigation — empty no-op callbacks (`onPressed: () {}`) are
   blocked by `SEC-06`. Conversely, `← Back`, system back (`PopScope`), and
   `Cancel Transaction` MUST lock deterministically during `READING_CHIP`,
   `AUTHORIZING`, `UNKNOWN_TIMEOUT`, `COMPENSATING`, and `01C` Boot Recovery
   (`UI-03`), while `Start New Sale` on `04B` MUST remain unlocked during all
   printer faults (`UI-04`).
4. **Dual-Viewport Interactive & Golden Verification:** Every screen and modal
   state MUST be verified across both **`1180x820` Landscape Countertop Tablet**
   and **`390x844` Portrait Handheld Smart EDC** viewports with bundled real
   fonts (`Alata`, `Instrument Sans`, `Source Code Pro`), zero `RenderFlex`
   overflow (`UI-01`, `UI-02`), passing Flutter `AccessibilityGuideline` checks
   for `>= 48dp` touch targets, labeled tap targets, and contrast (`UI-05`,
   `TOK-06`), and live widget interaction tests exercising real user gestures
   rather than static visibility assertions alone.
5. **Production Binary Purity & Redaction:** `lib/main_production.dart` MUST
   remain 100% transitively free of `lib/features/chaos_console/` and all
   `Simulated*`/`Mock*` adapters (`SEC-01`), and every UI log/receipt/detail
   surface MUST mask cardholder data via `PanMasker.sanitize()` (`SEC-02`).
