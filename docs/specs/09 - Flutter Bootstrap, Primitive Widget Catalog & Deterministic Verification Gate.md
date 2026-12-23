**AegisTill Self-Healing Enterprise mPOS & EDC Orchestration Engine**\
*Target Platforms: 10-inch Countertop Tablet Landscape (1180x820) & Handheld Smart EDC Portrait (390x844 · PAX A920 / Sunmi V2s)*

# Executive Summary

This document is the authoritative engineering bootstrap and enforcement contract for implementing AegisTill mPOS in Flutter so an AI coding agent or human engineer can build the entire 26-screen system with 1:1 visual fidelity, zero cross-screen drift, and mathematically verified financial invariants. It synthesizes the Apple HIG Design System (Doc 00), all Stitch screen specs (Docs 01-06), the Drift/SQLCipher WAL & FSM Blueprint (Doc 07), the Sandbox HAL Integration Guide (Doc 08), and a 3-tier deterministic verification gate modeled after [SulaksanaPutra/expense-app](https://github.com/SulaksanaPutra/expense-app) and adapted natively to Flutter/Dart.

Part 1: Step-by-Step Flutter Project Bootstrap

# 1.1 Toolchain & SDK Pins

Lock the exact Flutter and Dart toolchain before writing any application code to prevent golden-test pixel drift across developer machines and CI runners:

- **Flutter SDK**: 3.27.x (pinned via FVM in .fvmrc and .github/workflows/)

- **Dart SDK**: \>=3.6.0 \<4.0.0

- **Static Analysis**: very_good_analysis + import_lint + custom deterministic verification scripts in verifications/tier1/

- **Visual Regression**: alchemist (headless golden tests locked to 1180x820 and 390x844 at devicePixelRatio: 1.0)

# 1.2 Exact Bootstrap CLI Sequence

Run these commands in order to scaffold the repository with strict flavor isolation (staging_mock vs production):

# 1. Initialize Flutter project with pinned FVM version

fvm use 3.27.4 --force

fvm flutter create --org com.aegistill --platforms=android,ios,web aegistill_mpos

cd aegistill_mpos

\# 2. Scaffold Hexagonal + Feature-First directories

mkdir -p lib/core/{theme,constants,errors,utils,clock,di,routing}

mkdir -p lib/core/ui/{primitives,overlays,layout}

mkdir -p lib/domain/{entities,enums,fsm,value_objects,usecases}

mkdir -p lib/ports

mkdir -p lib/adapters/{database,gateway,edc,printer,security}

mkdir -p lib/features/{boot_shift,pos_register,payment_execution,receipt_offline,supervisor_console,chaos_console}/{presentation/{screens,widgets,bloc},application}

mkdir -p assets/fonts

mkdir -p test/{unit,widget,goldens,integration}

mkdir -p verifications/{checklists,tier1/{arch,tokens,financial,db,security,scripts},tier2,tier3}

\# 3. Run code generation after creating Drift/Freezed models

fvm dart run build_runner build --delete-conflicting-outputs

# 1.3 Locked pubspec.yaml Dependency Stack

Every dependency maps directly to Specs 00-08. No overlapping state managers (no Provider/Riverpod/GetX mixed with BLoC) and no unapproved UI kits:

| Category | Package | Role & Architectural Alignment |
|----|----|----|
| State Management | flutter_bloc, equatable | Deterministic event-driven FSM/BLoC orchestration for Checkout Saga, Cart, Shift, and Supervisor Console |
| Immutable Models | freezed_annotation, json_annotation | Exhaustive sealed union states and immutable value objects (zero mutable entity leaks) |
| Encrypted Local WAL | drift, sqlcipher_flutter_libs, sqlite3, path_provider, path | AES-256 encrypted SQLite Write-Ahead Log (journal_mode=WAL, synchronous=FULL) per Spec 07 |
| Keystore & Security | flutter_secure_storage | Android Keystore / iOS Secure Enclave wrapping for SQLCipher master key |
| Navigation | go_router | Declarative, guarded routing with single-flight lock redirect during READING_CHIP / AUTHORIZING |
| Dependency Injection | get_it | Composition root wiring Ports (PaymentGatewayAdapter, EdcDriver, ReceiptPrinterDriver) to Staging vs Production Adapters |
| Networking & IDs | dio, uuid | mTLS/HTTPS gateway client with Idempotency-Key UUIDv7 generation |
| Hardware & QR | mobile_scanner, qr_flutter, intl | 1D/2D SKU & Supervisor Override QR scanning, high-contrast QRIS/Receipt QR rendering, IDR formatting |
| Iconography | lucide_icons_flutter (or cupertino_icons) | Clean thin-stroke Apple-style outline iconography matching Stitch screens |
| Dev & Verification | build_runner, drift_dev, freezed, json_serializable, very_good_analysis, import_lint, mocktail, bloc_test, alchemist, glados | Codegen, strict linting, layer boundary enforcement, BLoC testing, headless 1:1 Golden tests, property-based financial invariant testing |

# 1.4 Compile-Time Flavor & Chaos Isolation

Per Spec 06, Chaos Fault Injection (features/chaos_console/) MUST be completely stripped from production binaries via compile-time constants and separate entrypoints:

- **Staging Entrypoint (lib/main_staging.dart)**: Launched with --dart-define=FLAVOR=staging_mock --dart-define=ENABLE_CHAOS=true. Wires MockHalEdcAdapter, MockEscPosPrinterAdapter, SandboxPaymentGatewayAdapter, and registers /chaos route.

- **Production Entrypoint (lib/main_production.dart)**: Launched with --dart-define=FLAVOR=production --dart-define=ENABLE_CHAOS=false. Never imports features/chaos_console/ or any mock adapter; tree-shaker eliminates 100% of chaos symbols.

# 1.5 Font Bundling & Golden Test Harness (test/flutter_test_config.dart)

Flutter's default test runner replaces all fonts with solid black boxes ("Ahem"), making visual 1:1 inspection impossible. Bundle Inter (Regular, Medium, SemiBold, Bold) and JetBrainsMono (Regular, Medium, Bold) in assets/fonts/, declare them in pubspec.yaml, and load them globally in test/flutter_test_config.dart:

import 'dart:async';

import 'package:alchemist/alchemist.dart';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';

Future\<void\> testExecutable(FutureOr\<void\> Function() testMain) async {

TestWidgetsFlutterBinding.ensureInitialized();

await \_loadAppFonts();

return AlchemistConfig.runWithConfig(

config: const AlchemistConfig(

platformGoldensConfig: PlatformGoldensConfig(enabled: true),

ciGoldensConfig: CiGoldensConfig(enabled: true, obscureText: false, renderShadows: true),

),

run: testMain,

);

}

Future\<void\> \_loadAppFonts() async {

final inter = FontLoader('AegisSans')

..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))

..addFont(rootBundle.load('assets/fonts/Inter-Medium.ttf'))

..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'))

..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'));

final mono = FontLoader('AegisMono')

..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'))

..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Bold.ttf'));

await Future.wait(\[inter.load(), mono.load()\]);

}

# 1.6 ThemeData Hardening (Eliminating Material 3 Visual Drift)

Material 3 (useMaterial3: true) adds unwanted purple surfaceTintColor, elevated drop shadows, and oversized tap padding that break the Apple HIG flat aesthetic. Lock lib/core/theme/aegistill_theme.dart with:

- scaffoldBackgroundColor: AegisColors.canvas (#F5F5F7)

- cardTheme: CardThemeData(color: AegisColors.surface, surfaceTintColor: Colors.transparent, elevation: 0, shape: RoundedRectangleBorder(borderRadius: AegisRadii.card, side: BorderSide(color: AegisColors.border, width: 1)))

- dialogTheme and bottomSheetTheme: surfaceTintColor: Colors.transparent, backgroundColor: AegisColors.surface

- materialTapTargetSize: MaterialTapTargetSize.shrinkWrap (touch targets are explicitly sized to 48-56dp inside our primitives)

Part 2: Complete Design Token & Layout Constraint Specification

All visual values MUST live exclusively in lib/core/theme/aegistill_tokens.dart (exposed via ThemeExtension\<AegisTokens\>). Direct hex literals or Colors.\* in feature screens are blocked by Gate TOK-01.

# 2.1 Color Token Table (AegisColors)

| Token Category | Dart Constant | Hex Value | Strict Usage Rule |
|----|----|----|----|
| Canvas | canvas | \#F5F5F7 | Primary screen backdrop across Screens 01-06 |
| Surface | surface | \#FFFFFF | Elevated cards, modals, drawers, popovers, top status bar |
| Surface Inset | surfaceInset | \#F2F2F7 | Grouped pill tracks, float display, hero callouts, refund strip, settings lists |
| Surface Subtle | surfaceSubtle | \#F9FAFB | Monospace terminal stream (06A light mode), QR quiet-zone inset, footer captions |
| Border Hairline | border | \#E5E5EA | Mandatory 1.0px (or 0.5px high-DPI) card and pill border |
| Divider Subtle | divider | \#F2F2F7 | Internal row dividers inside cards and menus |
| Ink Primary | inkPrimary | \#1D1D1F | Deep charcoal primary copy (never pure \#000000) |
| Ink Secondary | inkSecondary | \#6E6E73 | Subtitles, metadata labels, inactive tabs |
| Ink Muted | inkMuted | \#8E8E93 | Micro-captions, uppercase category tags (BEV, PST, MRC), disabled lock text |
| Brand Primary | brandBlue | \#0071E3 | Primary CTAs, active tabs, icons, links, focus outlines |
| Brand Hover/Press | brandBluePressed | \#0062C4 | Pressed state for primary CTAs |
| Brand Soft Tint | brandBlueSoft | \#E8F2FD | Product/category icon badges, active filter pills, item count badge, discount pill |
| Success | success / successSoft / successInk | \#34C759 / \#ECFDF5 / \#065F46 | Ready dots, Paid stepper pills, 4A Confirmation hero, 3-Way EOD Match, Committed ledger pills |
| Success Border | successBorder | \#A7F3D0 | 1px border on Confirmation hero, Scan match banner, EOD banner |
| Warning | warning / warningSoft / warningInk | \#FF9500 / \#FFF7ED / \#9A3412 | Exception pill, 1C Boot Recovery header, 3C Timeout Recovery, 4B Printer Fault, 6A Staging Guard (#FFFBEB / \#FDE68A / \#92400E), Chaos Switch ON (#F59E0B) |
| Critical | critical / criticalSoft / criticalInk | \#FF3B30 / \#FEF2F2 / \#991B1B | 1D PIN Lockout, 3D Leg 2 Declined, 5A Reversal Pending, 5C Refund CTA, Reset Sandbox DB |

# 2.2 Typography & Numeric Constraints (AegisTypography)

- **Primary Font Family**: AegisSans (SF Pro Display/Text on iOS/macOS, bundled Inter on Android/Test).

- **Monospace Font Family**: AegisMono (SF Mono / JetBrains Mono) — strictly restricted to Order IDs (#ORD-4092), RRN, Auth codes, Terminal IDs (AGT-9942), Double-Entry Ledger rows, and Screen 06A/06B inspector panes.

- **Tabular Figures Rule**: Every currency amount (Rp XX.XXX), quantity counter, timestamp, and countdown timer MUST set fontFeatures: const \[FontFeature.tabularFigures()\].

- **Type Scale**:

  - displayHero: 32sp Bold, tracking -0.5, tabular (Payment amount, Confirmation total, Split remaining)

  - displayTotal: 24sp Bold, tabular (Register Grand Total, Open Shift title, Float value)

  - headlineCard: 18sp Bold (Modal/Drawer titles, Confirmation headline)

  - titleSection: 16sp SemiBold/Bold (Current Order, Supervisor Console, Product titles)

  - bodyRegular: 14sp Regular/Medium (List items, buttons, inputs)

  - bodyCompact: 13sp Regular/SemiBold (Subtitles, table cells, exception descriptions)

  - caption: 12sp Medium/SemiBold (Status pills, metadata rows, filter chips)

  - microUppercase: 11sp Bold, uppercase, tracking +0.5 (Section headers, category tags BEV/PST/MRC, table headers, Staging Guard banner)

# 2.3 Geometry, Spacing & Touch Target Constraints

- **Spacing Grid**: Strict 4pt base scale (xs: 4, sm: 8, md: 12, lg: 16, xl: 20, xxl: 24).

- **Corner Radii (AegisRadii)**:

  - sheet: 20dp (Centered modals 1C, 2B, 2G, 2H, 3C, 4C, slide-over drawer leading edge 2F)

  - heroCard: 24dp (Centered payment focus card 3A, 3B, 3D, 3E)

  - card: 16dp (Main panels, cart card, confirmation card, inspector pane)

  - tile: 14dp (Top floating bar 2A, product grid tiles, tender option cards, held order cards)

  - control: 12dp (Primary/secondary buttons, inputs, keypad keys, inset rows)

  - compact: 8dp–10dp (Segmented control inner pills, inline action buttons, table containers)

  - pill: 999dp (Status chips, filter chips, count badges, Saga stepper pills)

- **Touch Target Floor**: Primary cashier controls (product tiles, PIN keys, tender cards, primary CTAs) MUST have minimum 48dp height (52-56dp preferred for CTAs, 64x64dp for PIN keys).

- **Elevation**: Base layer is flat with 1px \#E5E5EA border (zero shadow). Overlays/modals/drawers use a single diffused shadow (BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 8))).

# 2.4 Dual Form-Factor Breakpoints

- **Landscape Tablet (width \>= 900dp, primary reference 1180x820)**: 2-column split layouts (45/55 on 01A, 62/38 on 02A, 50/50 on 04A and 06A/06B), centered 480-640dp modals, right-anchored 440-480dp slide-over drawers.

- **Handheld Smart EDC Portrait (width \< 900dp, primary reference 390x844 PAX A920 / Sunmi V2s)**: Single-column vertical stack, 2-column product grid on 02A with a fixed 64dp bottom cart dock (4 items · Rp 163.836 \| Review Cart -\>) opening a 90% height bottom sheet, stacked vertical Saga stepper pills on 03A/03D, full-screen route push for 05C, and bottom-sheet presentation for 04C.

# 2.5 Harmonized Domain & Copy Constraints (Audit Fixes Locked In)

1.  **Single Store/Terminal/Cashier Source of Truth**: Every screen reads SessionContext (storeName: "Kala Roastery", registerLabel: "Reg 01", terminalId: "AGT-9942", active cashier from 01A) — never hardcode mismatched store or cashier strings across screens.

2.  **IDR-Only Currency Everywhere**: Every monetary value across Screens 01-06 (including 06B Double-Entry Ledger) is formatted strictly in IDR (Rp XX.XXX) from integer minor units. Zero USD (\$) strings allowed.

3.  **Dynamic Cross-Screen Counters**: Exception count pill on 02A & 02I binds live to ExceptionQueueBloc.openCount (matching 05A). Cart item count pill (4 items) and Held count (Held (2)) bind live to CartBloc.

4.  **Intentional Light-Mode Console (Screen 06)**: Screens 06A and 06B deliberately use a light-mode inspector card (#FFFFFF container + \#F9FAFB terminal/table surface) with a persistent ← Register back button in the amber staging banner and horizontally scrollable non-clipping ledger table.

5.  **Clarity & Copy Hygiene**: Zero em-dashes (—) in UI copy (use :, ·, or -). Never render raw MAC addresses, SQLite WAL offsets, or JSON payloads on default production screens 01-05.

Part 3: Exhaustive Primitive Widget & Component Catalog

Every single visual element across all 26 Stitch screens (plus added Cash Tender 03E, Switch Printer, and Supervisor Override QR flows) is decomposed below into 20 Core Primitives and 10 Composite Components. AI agents MUST compose screens exclusively from these widgets rather than writing ad-hoc Container / ElevatedButton trees.

# 3.1 Core Primitives (lib/core/ui/primitives/)

| \# | Widget Class & File Path | Key Props / API | Visual Spec & States | Used On Screens |
|----|----|----|----|----|
| 1 | AegisSurfaceCard(aegis_surface_card.dart) | child, padding, radius (default 16), borderColor, backgroundColor, onTap | \#FFFFFF fill, 1px \#E5E5EA hairline, zero M3 tint, optional press ripple | All (01-06) |
| 2 | AegisInsetContainer(aegis_inset_container.dart) | child, padding, radius (default 12), bordered | \#F2F2F7 fill, optional 0.5px \#E5E5EA stroke | 01A, 01B, 02B, 02E, 02H, 04C, 05C |
| 3 | AegisPrimaryButton(aegis_primary_button.dart) | label, icon, onPressed, isLoading, isLocked, height (default 50) | \#0071E3 fill, white bold text, radius 12/14, 50% opacity when disabled, spinner when loading | 01A, 01C, 02A, 02B, 02E, 02F, 02G, 03B, 03E, 04A, 04B, 05A, 05D |
| 4 | AegisSecondaryButton(aegis_secondary_button.dart) | label, icon, iconColor, onPressed, height (default 44), isLocked | \#FFFFFF fill, 1px \#E5E5EA border, \#1D1D1F text; muted \#F9FAFB + lock icon when isLocked | 01D, 02A, 03A, 03C, 04A, 04B, 06A, 06B |
| 5 | AegisDestructiveButton(aegis_destructive_button.dart) | label, variant (solid \| outlined \| tonal \| textOnly), onPressed | Solid \#FF3B30 (05C), Outlined \#FF3B3033 (05A), Tonal \#FEE2E2 (06A), Text-only \#FF3B30 (02F) | 02F, 05A, 05C, 06A, 06B |
| 6 | AegisStatusPill(aegis_status_pill.dart) | label, tone (ready \| warning \| critical \| offline \| info \| neutral), leadingIcon, showChevron, onTap | 999px pill, 6px semantic dot, tabular text; supports interactive tap for diagnostics/offline/exceptions | 01A, 02A-02I, 04A-04C, 05A-05D, 06A |
| 7 | AegisCountBadge(aegis_count_badge.dart) | label, tone (blueSoft \| neutral \| amber \| greenSoft) | Compact 999px pill: \#E8F2FD/#0071E3 ("4 items"), \#F2F2F7 ("Held (2)"), \#FEF3C7 (exception count) | 02A, 02F, 02G, 02I |
| 8 | AegisIconBadge(aegis_icon_badge.dart) | icon, size (36 \| 44 \| 48 \| 64), tone (blueSoft \| greenSoft \| redSoft \| solidBlue), circular | Rounded 12px or circular icon container for store badge, catalog tiles, tender cards, confirmation check, lockout | 01A, 01D, 02A, 02B, 02H, 02I, 03A, 03D, 04A |
| 9 | AegisSegmentedControl\<T\>(aegis_segmented_control.dart) | segments, selected, onChanged, trackColor (#F2F2F7 \| \#E5E5EA) | Sliding pure-white active pill with subtle shadow (0 1px 3px rgba(0,0,0,0.12)), 40px height | 02A/02E, 04A, 04C, 05A-05D, 06A/06B |
| 10 | AegisFilterChip(aegis_filter_chip.dart) | label, icon, selected, activeStyle (blueSoft \| charcoal), onTap | 999px pill; blueSoft (#E8F2FD + \#0071E3 border) on Register 02A, charcoal (#1D1D1F) on History 05B | 02A, 05B |
| 11 | AegisCurrencyText(aegis_currency_text.dart) | amountMinor (int ONLY), style, showSign, color | Formats integer IDR (Rp 163.836 / -Rp 16.400) with mandatory tabularFigures(); rejects double at compile time | All (01-06) |
| 12 | AegisQtyStepper(aegis_qty_stepper.dart) | quantity, onIncrement, onDecrement | Pill container \#F2F2F7 with 1px \#E5E5EA, circular - / + buttons (40-44dp hit zone), bold tabular count | 02A-02I |
| 13 | AegisSearchField(aegis_search_field.dart) | controller, placeholder, onChanged, onScanTap | 44dp height, \#FFFFFF fill, 1px \#E5E5EA, radius 12, leading search icon, optional trailing \#0071E3 barcode button | 02A, 05B |
| 14 | AegisNumericKeypad(aegis_numeric_keypad.dart) | mode (pinCircular \| currencyGrid), randomizeDigits, onDigit, onClear, onBackspace, onTripleZero | 3x4 tactile grid; 64x64 circular keys (01A) or 56dp rounded-12 keys with 000 (02E) | 01A, 02E |
| 15 | AegisPinDots(aegis_pin_dots.dart) | length (default 6), filledCount, hasError | 6 circular 12px dots (#1D1D1F filled, \#C7C7CC hollow); shake + red tint on error | 01A |
| 16 | AegisIosSwitch(aegis_ios_switch.dart) | value, onChanged, activeColor (default \#F59E0B), semanticLabel | 44x26dp iOS-style switch with smooth thumb translation for Chaos Fault injectors | 06A, 06B |
| 17 | AegisSettingsGroup & AegisKeyValueRow(aegis_settings_group.dart) | sectionHeader, children, label, value, leadingIcon, trailing, isMonoValue | Apple Settings grouped card with uppercase 11px header and 0.5px row dividers | 01B, 01C, 02C, 05C, 06A |
| 18 | AegisCalloutBanner(aegis_callout_banner.dart) | title, message, tone (amber \| green \| red \| blue), actions, icon | Rounded 10-14dp semantic container for inline alerts, printer recovery, EOD clearance, and Staging Guard | 01C, 02D, 02G, 04B, 05D, 06A, 06B |
| 19 | AegisQrCanvas(aegis_qr_canvas.dart) | payload, size (160 \| 240), centerBadgeLabel | Pure-white 24px quiet zone + crisp high-contrast vector QR code (qr_flutter) | 01D (override), 03B (QRIS), 04A (receipt) |
| 20 | AegisCountdownBadge(aegis_countdown_badge.dart) | remainingDuration, prefix, tone (red \| amber), size (pill \| hero) | Monotonic-clock-driven MM:SS tabular display; pill (03B "Expires in 04:42") or 44pt hero (01D "04:59") | 01D, 03B |

# 3.2 Composite Domain Components & Overlays (lib/core/ui/overlays/ & Feature Widgets)

| \# | Component Class & Path | Role & Composition | Responsive & Behavioral Rules | Used On Screens |
|----|----|----|----|----|
| 21 | AegisModalSheet(core/ui/overlays/aegis_modal_sheet.dart) | Frosted-glass dimmed dialog (480-640dp, radius 20) with header/body/footer | Supports isDismissible: false + PopScope(canPop: false) for blocking 01C Boot Recovery & 03C Timeout Recovery; becomes bottom sheet on 390px | 01B, 01C, 01D (QR), 02B, 02D, 02G, 02H, 03C, 04B (printer), 04C |
| 22 | AegisSlideOverDrawer(core/ui/overlays/aegis_slide_over_drawer.dart) | Right-anchored 440-480dp full-height sheet (20px left radius) | Adapts to full-screen navigation push on 390px portrait | 02F (Held Orders), 05C (Transaction Detail) |
| 23 | AegisAnchoredPopover(core/ui/overlays/aegis_anchored_popover.dart) | 310-320dp floating overlay anchored to trigger widget with caret | Dismisses on outside tap; zero full-screen blur scrim | 02C (Tax/Ledger Details), 02I (Cashier Menu) |
| 24 | AegisTopStatusBar(core/ui/layout/aegis_top_status_bar.dart) | Unified top bar supporting 3 variants: registerFloating, minimalNav, stagingGuard | Reads SessionContext & live peripheral/exception BLoCs; stagingGuard ALWAYS includes ← Register button | All (01-06) |
| 25 | AegisProductTile(features/pos_register/.../product_tile.dart) | Catalog grid card (AegisSurfaceCard + AegisIconBadge + SKU tag + AegisCurrencyText) | 3-column grid on tablet, 2-column grid on handheld; \>= 112dp height | 02A |
| 26 | AegisCartPanel(features/pos_register/.../cart_panel.dart) | Header (Current Order, AegisCountBadge, Held (n), Order ID, Clear), line items, discount toggle, financial summary, action footer | Right 38% pane on tablet; 64dp sticky bottom dock + 90% bottom sheet on 390px | 02A-02I |
| 27 | AegisSagaStepper(features/payment_execution/.../saga_stepper.dart) | Multi-leg split-tender status pills (Paid, Authorizing, Releasing Hold..., Declined) | Horizontal row on tablet; stacked 2-row capsules on 390px; previous legs non-interactive | 03A, 03B (when split), 03D |
| 28 | AegisPaymentHeroCard(features/payment_execution/.../payment_hero_card.dart) | Centered 540-560dp card (24px radius) switching between EDC pulse (03A), Dynamic QRIS (03B), Saga Compensation checklist (03D), and Cash Tender calculator (03E) | Hard-locks Cancel button during READING_CHIP and AUTHORIZING FSM states | 03A, 03B, 03D, 03E |
| 29 | AegisDoubleEntryLedgerTable(core/ui/primitives/aegis_ledger_table.dart) | Balanced DR/CR monospace audit table with IDR AegisCurrencyText, status pill, and hash | Wrapped in SingleChildScrollView(scrollDirection: Axis.horizontal) so Cryptographic Hash never clips; light-mode surface on 06B | 02C (disclosure), 05C, 06B |
| 30 | AegisFsmLogStream(features/chaos_console/.../fsm_log_stream.dart) | Light-mode monospaced live tail log viewer (#F9FAFB canvas, semantic amber/blue/green rows, LIVE TAIL (100ms) badge) | Enforces PanMasker.sanitize() on every line before render so PAN/PIN/Track-2 never appear | 06A |

Part 4: Opinionated Architecture, Folder Structure, File Naming & Layering Rules

# 4.1 Chosen Architectural Pattern & Rationale

AegisTill adopts **Feature-First + Hexagonal (Ports & Adapters) + BLoC/Cubit**, combining Flutter's official Separation-of-Concerns architecture guide ([Flutter App Architecture Guide](https://docs.flutter.dev/app-architecture/guide)) with the Hexagonal WAL/FSM topology mandated in Specs 00, 07, and 08.

**Why this exact pattern is mandatory for AegisTill:**

6.  **Hardware & Gateway Decoupling (Hexagonal Ports & Adapters)**: The business core (Write-Ahead Log + Monotonic FSM + Saga Coordinator) must run identically on a PAX A920 Smart EDC (AIDL), a countertop iPad (TCP/BLE companion), a Staging Mock HAL, and headless CI tests. Keeping lib/domain/ and lib/ports/ 100% pure Dart (zero flutter/material.dart, zero drift, zero dio) guarantees that every one of the 19 edge failure modes can be property-tested in milliseconds without touching hardware.

7.  **Feature-First Scalability**: Grouping UI screens, modals, feature widgets, and BLoCs under lib/features/\<module\>/ prevents 26 screens from turning into giant horizontal screens/ and blocs/ dumping grounds, and lets our verification gate route changed files by aspect (verifications/checklists/\*.yaml) just like expense-app.

8.  **BLoC/Cubit for Deterministic Finite-State Machines**: Unlike mutable ChangeNotifiers or ad-hoc setState, flutter_bloc enforces explicit Event -\> Transition -\> Immutable State pipelines. Every payment leg transition (INITIATED -\> IN_FLIGHT -\> UNKNOWN_TIMEOUT -\> PAID -\> SETTLED) becomes auditable, replayable, and streamable directly to Screen 06A's live FSM inspector.

9.  **Zero-Leakage Production Builds**: Keeping features/chaos_console/ isolated in its own feature folder and wired exclusively in main_staging.dart ensures --dart-define=ENABLE_CHAOS=false produces a production binary with zero chaos surface area.

# 4.2 Authoritative Folder Structure

aegistill_mpos/

├── AGENTS.md \# Machine-readable agent contract (verified for drift by ARCH-08)

├── pubspec.yaml \# Locked dependency stack + bundled AegisSans & AegisMono fonts

├── analysis_options.yaml \# very_good_analysis + custom strict rules + import_lint

├── lib/

│ ├── main_staging.dart \# Staging composition root (ENABLE_CHAOS=true, Mock HAL + Chaos route)

│ ├── main_production.dart \# Production composition root (ENABLE_CHAOS=false, zero chaos imports)

│ ├── app.dart \# Root MaterialApp.router wired with AegisTheme & GoRouter

│ ├── core/

│ │ ├── theme/

│ │ │ ├── aegistill_tokens.dart \# SINGLE source of truth for all colors, typography, radii, spacing

│ │ │ └── aegistill_theme.dart \# Hardened ThemeData (M3 surfaceTintColor: transparent, elevation: 0)

│ │ ├── clock/

│ │ │ └── dual_clock.dart \# DualClock port (server_synced_ms + monotonic_ms via Stopwatch/native)

│ │ ├── constants/

│ │ │ └── pos_invariants.dart \# PPN 11%, offline caps (10 txns / Rp 2.000.000), 750ms tap debounce

│ │ ├── errors/

│ │ │ └── aegis_failure.dart \# Sealed Failure hierarchy (HardwareFault, TimeoutUnknown, LedgerDrift)

│ │ ├── utils/

│ │ │ ├── idr_formatter.dart \# Pure int64 minor-unit IDR formatter + Banker's Rounding helper

│ │ │ └── pan_masker.dart \# Mandatory PAN / PIN / Track-2 sanitizer for all logs & telemetry

│ │ ├── di/

│ │ │ └── service_locator.dart \# GetIt composition root (staging vs production adapter registration)

│ │ ├── routing/

│ │ │ └── app_router.dart \# GoRouter with single-flight navigation lock guard during payment auth

│ │ └── ui/

│ │ ├── primitives/ \# 20 pure atomic widgets (AegisSurfaceCard, AegisCurrencyText, etc.)

│ │ ├── overlays/ \# AegisModalSheet, AegisSlideOverDrawer, AegisAnchoredPopover

│ │ └── layout/ \# AegisTopStatusBar, AegisResponsiveScaffold (1180x820 vs 390x844)

│ ├── domain/ \# 100% PURE DART (zero Flutter, Drift, Dio, or Adapter imports)

│ │ ├── entities/ \# OrderEntity, PaymentLegEntity, LedgerEntryEntity, ShiftSession

│ │ ├── enums/ \# OrderStatus, TenderType, PaymentLegState, ExceptionEventType

│ │ ├── value_objects/ \# MoneyIdr (int64 wrapper), IdempotencyKey (UUIDv7), MaskedPan

│ │ ├── fsm/ \# PaymentLegFsm (strict monotonic forward-only transition table)

│ │ └── usecases/ \# CalculateCartTotals, ExecuteCheckoutSaga, ReconcileEodBatch

│ ├── ports/ \# Pure Dart abstract interfaces (Hexagonal boundaries)

│ │ ├── payment_gateway_port.dart \# PaymentGatewayPort (QRIS, E-Wallet, inquiry, refund)

│ │ ├── edc_driver_port.dart \# EdcDriverPort (tap/dip, auth stream, reversal, disconnect events)

│ │ ├── receipt_printer_port.dart \# ReceiptPrinterPort (ESC/POS print, paper status stream, switch)

│ │ ├── wal_repository_port.dart \# WalRepositoryPort (atomic WAL writes, double-entry ledger, offline queue)

│ │ └── attestation_port.dart \# AttestationPort (Play Integrity / App Attest, SIM/ICCID binding)

│ ├── adapters/ \# Concrete infrastructure implementations of lib/ports/

│ │ ├── database/ \# Drift + SQLCipher schema, DAOs, PRAGMA initializer, migrations

│ │ ├── gateway/ \# XenditSandboxAdapter, MidtransSandboxAdapter, CloudBffAdapter

│ │ ├── edc/ \# SimulatedHalEdcAdapter, PaxAidlEdcAdapter, SerialEcrEdcAdapter

│ │ ├── printer/ \# SimulatedEscPosPrinterAdapter, BluetoothEscPosPrinterAdapter

│ │ └── security/ \# KeystoreKeyProvider, PlatformAttestationAdapter

│ └── features/ \# Feature-First UI + BLoC modules (one per Stitch Doc 01-06)

│ ├── boot_shift/ \# 01A ShiftOpenScreen, 01B DiagnosticsSheet, 01C BootRecoveryModal, 01D LockoutCard

│ ├── pos_register/ \# 02A RegisterScreen, 02B/2D SplitSheet, 02C TaxPopover, 02E Keypad, 02F HeldDrawer, 02G Scanner, 02H TenderPicker, 02I CashierPopover

│ ├── payment_execution/ \# 03A EdcScreen, 03B QrisScreen, 03C TimeoutOverlay, 03D SagaCompScreen, 03E CashTenderScreen

│ ├── receipt_offline/ \# 04A ReceiptConfirmedScreen, 04B PrinterFaultCard, 04C OfflineQueueSheet

│ ├── supervisor_console/ \# 05A ExceptionsTab, 05B HistoryTab, 05C TxDetailDrawer, 05D EodTab

│ └── chaos_console/ \# 06A FaultInjectorScreen (Light Mode), 06B LedgerViewerTab (Staging ONLY)

├── test/

│ ├── flutter_test_config.dart \# Global FontLoader (AegisSans + AegisMono) + Alchemist config

│ ├── unit/ \# Pure domain, Banker's rounding, FSM monotonic & PBT (glados) tests

│ ├── widget/ \# Interaction & state-guard widget tests (locked Cancel, non-blocking 4B)

│ └── goldens/ \# 1:1 Alchemist golden tests at 1180x820 and 390x844 per screen

└── verifications/ \# 3-Tier Deterministic Verification Gate (modeled on expense-app)

├── checklists/ \# Aspect-routed YAML contracts (architecture, design-tokens, financial, db, security, ui-ux)

├── tier1/ \# Fast deterministic local gate + aspect router + verify_self_test.dart

├── tier2/ \# Golden 1:1 visual audit, PAN/PII security triage, mutation gate

└── tier3/ \# 19-failure-mode E2E chaos harness + regression ratchet

# 4.3 Strict File Naming Conventions

Every file in lib/ and test/ MUST obey these suffixes (enforced by ARCH-07):

- Full-canvas screens: \*\_screen.dart (e.g., pos_register_screen.dart, edc_payment_screen.dart)

- Centered modal overlays: \*\_modal.dart or \*\_sheet.dart (e.g., boot_recovery_modal.dart, split_tender_sheet.dart)

- Slide-over side drawers: \*\_drawer.dart (e.g., held_orders_drawer.dart, tx_detail_drawer.dart)

- Anchored popovers: \*\_popover.dart (e.g., tax_breakdown_popover.dart, cashier_session_popover.dart)

- State machines: \*\_bloc.dart / \*\_cubit.dart, \*\_event.dart, \*\_state.dart

- Hexagonal ports & adapters: \*\_port.dart (abstract interface), \*\_adapter.dart (concrete implementation)

- Golden tests: \*\_golden_test.dart (one per artboard group 01 through 06)

# 4.4 Unidirectional Layer Dependency Matrix (Enforced by import_lint + ARCH-01..05)

| Layer / Directory | MAY Import | MUST NEVER Import |
|----|----|----|
| lib/domain/\*\* | Dart core, equatable, freezed_annotation, lib/domain/\*\*, lib/ports/\*\*, lib/core/errors/\*\*, lib/core/constants/\*\* | package:flutter/\*\*, lib/adapters/\*\*, lib/features/\*\*, drift, dio |
| lib/ports/\*\* | lib/domain/\*\*, lib/core/errors/\*\* | package:flutter/\*\*, lib/adapters/\*\*, lib/features/\*\* |
| lib/core/ui/primitives/\*\* | package:flutter/\*\*, lib/core/theme/\*\*, lib/core/utils/idr_formatter.dart | lib/features/\*\*, lib/adapters/\*\*, lib/ports/\*\*, flutter_bloc, get_it |
| lib/adapters/\*\* | lib/ports/\*\*, lib/domain/\*\*, lib/core/\*\*, infra SDKs (drift, dio, sqlcipher) | lib/features/\*\*, lib/core/ui/\*\* |
| lib/features/\<x\>/\*\* | lib/core/ui/\*\*, lib/core/theme/\*\*, lib/domain/\*\*, lib/ports/\*\*, own feature files | Other lib/features/\<y\>/\*\* internals, lib/adapters/\*\*, drift tables directly |
| lib/main_production.dart | lib/app.dart, production adapters | lib/features/chaos_console/\*\*, Simulated\*Adapter, Mock\*Adapter |

Part 5: Complete 3-Tier Deterministic Verification Gate

Modeled directly on the tiered verification architecture in [SulaksanaPutra/expense-app](https://github.com/SulaksanaPutra/expense-app), every rule below is machine-checked with exit code 0 (pass) or non-zero (fail). AI coding agents run the fast inner loop after every edit and the full --strict gate before finishing any task.

# 5.1 Gate Execution Commands (Put Verbatim in AGENTS.md)

# 1. Fast inner loop (routes only changed files via verifications/checklists/\*.yaml)

fvm dart run verifications/tier1/run_tier1_local.dart --aspect=changed

\# 2. Targeted aspect run: architecture \| design-tokens \| financial \| db-hal \| security \| ui-ux

fvm dart run verifications/tier1/run_tier1_local.dart --aspect=design-tokens

\# 3. Full pre-PR Tier 1 deterministic gate (mirrors CI; zero warnings allowed)

fvm dart run verifications/tier1/run_tier1_local.dart --strict

\# 4. Self-test proving every deterministic gate catches synthetic violations

fvm dart run verifications/tier1/verify_self_test.dart

\# 5. Tier 2 Visual 1:1 Golden Gate (1180x820 + 390x844, NO --update-goldens in CI!)

fvm flutter test --tags golden

\# 6. Tier 2 Production Binary Chaos-Strip Audit

fvm flutter build apk --release -t lib/main_production.dart --dart-define=ENABLE_CHAOS=false

fvm dart run verifications/tier2/verify_prod_chaos_stripped.dart

# 5.2 Complete Master Rule Registry (All 40 Enforced Rules — Zero Omitted)

## A. Architecture & Layer Boundary Rules (verifications/checklists/architecture.yaml)

| Rule ID | Tier | Verifier | Deterministic Enforcement Rule & Anti-Gaming Note |
|----|----|----|----|
| ARCH-01 | 1 | import_lint + verify_layer_boundaries.dart | Zero circular imports across lib/. Unidirectional dependency matrix (Section 4.4) enforced strictly. |
| ARCH-02 | 1 | verify_domain_purity.dart | Zero imports of package:flutter/, package:drift/, package:dio/, or lib/adapters/ anywhere inside lib/domain/ or lib/ports/. |
| ARCH-03 | 1 | verify_primitive_isolation.dart | Files in lib/core/ui/primitives/ MUST NOT import lib/features/, lib/adapters/, flutter_bloc, or get_it. |
| ARCH-04 | 1 | verify_cross_feature_isolation.dart | Feature modules (lib/features/\<A\>/) MUST NOT import internals of lib/features/\<B\>/; cross-feature navigation goes exclusively through AppRouter (go_router) and shared domain state. |
| ARCH-05 | 1 | verify_no_logic_in_widgets.dart | Widget files (\*\_screen.dart, \*\_modal.dart, \*\_sheet.dart, \*\_drawer.dart) MUST NOT call Dio, Drift DAOs, SharedPreferences, or raw arithmetic for tax/totals; all mutations dispatch BLoC events. |
| ARCH-06 | 1 | flutter analyze --fatal-infos --fatal-warnings | Clean pass under very_good_analysis with zero analyzer warnings or info lints. |
| ARCH-07 | 1 | verify_file_naming.dart | Every file under lib/features/\*\*, lib/ports/\*\*, and lib/adapters/\*\* matches its mandatory suffix (\_screen, \_sheet, \_modal, \_drawer, \_popover, \_bloc/\_cubit, \_port, \_adapter). |
| ARCH-08 | 1 | check_agents_md_drift.dart | Every command, path, and rule ID referenced in AGENTS.md exists on disk and matches verifications/checklists/\*.yaml (prevents doc/gate drift). |

## B. Design Token & Visual Discipline Rules (verifications/checklists/design-tokens.yaml)

| Rule ID | Tier | Verifier | Deterministic Enforcement Rule & Anti-Gaming Note |
|----|----|----|----|
| TOK-01 | 1 | verify_no_hardcoded_colors.dart | Zero Color(0x...), Color.fromARGB(...), Color.fromRGBO(...), or Colors.\<name\> literals outside lib/core/theme/aegistill_tokens.dart and aegistill_theme.dart (exception: Colors.transparent). |
| TOK-02 | 1 | verify_no_hardcoded_radii.dart | Zero BorderRadius.circular(\<num\>) or Radius.circular(\<num\>) outside aegistill_tokens.dart and lib/core/ui/primitives/. Feature screens MUST use AegisRadii.\*. |
| TOK-03 | 1 | verify_typography_tokens.dart | Zero raw TextStyle(fontSize: ...) declarations in lib/features/\*\*; screens MUST reference AegisTypography.\* or Theme.of(context).textTheme. |
| TOK-04 | 1 | verify_tabular_numerals.dart | Every currency display MUST use AegisCurrencyText; every timer/counter style MUST declare FontFeature.tabularFigures(). |
| TOK-05 | 1 | verify_m3_surface_tint.dart | aegistill_theme.dart MUST explicitly set surfaceTintColor: Colors.transparent and elevation: 0 on CardThemeData, DialogThemeData, and BottomSheetThemeData. |
| TOK-06 | 1 | verify_touch_targets.dart | Widget test & static AST check confirming all primary cashier buttons (AegisPrimaryButton, AegisProductTile, AegisNumericKeypad keys) enforce minHeight \>= 48.0. |
| TOK-07 | 1 | verify_copy_hygiene.dart | Zero em-dash characters (—) in any user-facing string literal under lib/ (Anti-Slop Rule R-02); zero USD (\$) currency literals anywhere in lib/ (including Screen 06B). |
| TOK-08 | 1 | verify_light_mode_06.dart | Confirms features/chaos_console/ uses light-mode inspector tokens (AegisColors.surface / AegisColors.surfaceSubtle), includes a ← Register navigation control, and wraps the 06B ledger table in horizontal scroll protection. |

## C. Financial, Currency, FSM & Clock Invariants (verifications/checklists/financial-invariants.yaml)

| Rule ID | Tier | Verifier | Deterministic Enforcement Rule & Anti-Gaming Note |
|----|----|----|----|
| FIN-01 | 1 | verify_no_float_money.dart | Zero double or num types for monetary fields (amount, price, total, tax, subtotal, discount, float, refunded, balance). Strict int (int64 minor units) or MoneyIdr value object ONLY. |
| FIN-02 | 1 | glados PBT (test/unit/tax_rounding_pbt_test.dart) | Across 1,000+ random integer carts, PPN 11% applies deterministic Banker's Rounding (round-half-to-even) and subtotal - discount + tax == total with zero fractional drift. |
| FIN-03 | 1 | glados PBT (test/unit/ledger_conservation_pbt_test.dart) | Every generated double-entry journal batch satisfies SUM(debit_minor) == SUM(credit_minor) (delta == 0) across sales, split-tenders, voids, partial refunds, and MDR fees. |
| FIN-04 | 1 | test/unit/payment_fsm_test.dart | Monotonic FSM enforces strictly forward-only transitions (INITIATED(0) -\> IN_FLIGHT(1) -\> UNKNOWN_TIMEOUT(2) -\> PAID(3) -\> SETTLED(4)); late out-of-order PENDING payloads after PAID are rejected deterministically. |
| FIN-05 | 1 | test/unit/idempotency_test.dart | Every payment intent generates a UUIDv7 idempotency_key; duplicate taps within 750ms or retry storms join the single in-flight future without issuing a second gateway/EDC debit. |
| FIN-06 | 1 | verify_dual_clock_usage.dart | Zero DateTime.now() calls inside lib/domain/fsm/\*\* or timeout/TTL expiry evaluators. All TTLs (QRIS 5-min expiry, lockout countdown, offline 4-hour TTL) MUST use DualClock.monotonicMs. |
| FIN-07 | 1 | test/unit/refund_void_guard_test.dart | batch_status == OPEN forces zero-fee Void Transaction; batch_status == SETTLED forces Issue Refund capped strictly at refundable_remaining_minor (\>= 0, never over-refunded). |

## D. Database (Drift/SQLCipher) & HAL Invariants (verifications/checklists/db-hal.yaml)

| Rule ID | Tier | Verifier | Deterministic Enforcement Rule & Anti-Gaming Note |
|----|----|----|----|
| DB-01 | 1 | test/unit/sqlcipher_pragma_test.dart | Database open hook injects PRAGMA journal_mode = WAL, PRAGMA synchronous = FULL, PRAGMA foreign_keys = ON, PRAGMA busy_timeout = 5000, and Keystore-derived SQLCipher key before migrations. |
| DB-02 | 1 | verify_wal_before_io.dart | Static + unit verification that CheckoutSagaCoordinator persists PaymentLeg(INITIATED) to SQLite WAL *before* invoking EdcDriverPort.requestPayment() or PaymentGatewayPort.createQris(). |
| DB-03 | 1 | test/unit/drift_migration_test.dart | Drift schema migration test validates schemaVersion upgrades cleanly with zero data loss and enforces UNIQUE(idempotency_key) constraint. |
| DB-04 | 1 | verify_no_raw_sql_outside_dao.dart | Zero customSelect / customStatement calls outside lib/adapters/database/daos/\*\*. |
| DB-05 | 1 | test/unit/offline_cap_test.dart | Store-and-forward offline queue hard-blocks new offline authorizations when queuedCount \>= 10 OR exposureMinor \> 2000000 (Rp 2.000.000) OR item TTL exceeds 4 hours. |

## E. Security, Chaos Isolation & Anti-Slop Gates (verifications/checklists/security.yaml)

| Rule ID | Tier | Verifier | Deterministic Enforcement Rule & Anti-Gaming Note |
|----|----|----|----|
| SEC-01 | 1 & 2 | verify_prod_chaos_stripped.dart | lib/main_production.dart transitive import graph contains ZERO files from lib/features/chaos_console/ or Simulated\*/Mock\* adapters; release build symbol check confirms zero chaos strings in production binary. |
| SEC-02 | 1 | test/unit/pan_masker_test.dart + verify_no_raw_pan_logs.dart | Zero unmasked 13-19 digit PANs, CVVs, Track-2 strings, or PIN blocks in debugPrint, log, FSM stream, or SQLite audit logs (PanMasker.sanitize() mandatory). |
| SEC-03 | 1 | verify_no_hardcoded_secrets.dart | Regex scan across repo blocks API keys (xnd\_, SB-Mid-, sk_live\_, sk_test\_), raw SQLCipher passphrases, or private keys in source files. |
| SEC-04 | 1 | verify_suppression_gate.dart | Bans unapproved // ignore: or // ignore_for_file: analyzer suppressions unless paired with an explicit \# ticket: justification comment (prevents agents from silencing lints to cheat the gate). |
| SEC-05 | 1 | verify_production_stub_scan.dart | Fails build if any file under lib/ contains TODO, FIXME, UnimplementedError, throw 'not implemented', or hardcoded placeholder returns (return Future.value(true) stubs). |
| SEC-06 | 1 | verify_control_route_coverage.dart | Verifies every control in the Doc 02 Control-to-Screen Proof Matrix (Catalog, Keypad, Scanner, Held Orders, Tax Info, Split Payment, Charge, Cashier Popover, System Ready, EDC, Printer, Exceptions) binds to a live non-empty callback/route (zero dead controls). |

## F. UI/UX, Accessibility & 1:1 Golden Visual Gates (verifications/checklists/ui-ux.yaml)

| Rule ID | Tier | Verifier | Deterministic Enforcement Rule & Anti-Gaming Note |
|----|----|----|----|
| UI-01 | 2 | alchemist Golden Suite (1180x820) | Every screen artboard (01A-01D, 02A-02I, 03A-03E, 04A-04C, 05A-05D, 06A-06B) renders with bundled real fonts at 1180x820 (dpr: 1.0) and passes matchesGoldenFile against approved reference goldens (\<= 0.1% pixel diff tolerance). |
| UI-02 | 2 | alchemist Golden Suite (390x844) | Handheld Smart EDC portrait adaptation passes golden + zero RenderFlex overflowed exceptions across all primary screens and open sheets (PAX A920 form factor). |
| UI-03 | 1 | test/widget/payment_lock_guard_test.dart | Proves Cancel Transaction and ← Back are hard-disabled on 03A during READING_CHIP/AUTHORIZING, and 03C Timeout Recovery + 01C Boot Recovery are strictly non-dismissible (PopScope(canPop: false)). |
| UI-04 | 1 | test/widget/printer_decoupling_test.dart | Proves Start New Sale on 04B remains 100% enabled and clickable when ReceiptPrinterPort emits PAPER_OUT, LID_OPEN, or BLUETOOTH_TIMEOUT. |
| UI-05 | 1 | test/widget/accessibility_semantics_test.dart | Flutter AccessibilityGuideline (androidTapTargetGuideline, textContrastGuideline, labeledTapTargetGuideline) passes with zero violations on all screens and open modals. |
| UI-06 | 3 | verifications/tier3/chaos_e2e_harness.dart | Automated integration test injects all 19 Failure Modes from Spec 00 via MockHalEdcAdapter & SandboxPaymentGatewayAdapter, verifying deterministic self-healing recovery and zero double-charges before release graduation. |

# 5.3 Aspect-Routed Checklist Contract Example (verifications/checklists/design-tokens.yaml)

Mirroring SulaksanaPutra/expense-app/verifications/checklists/, each domain has a declarative YAML checklist that drives --aspect=changed:

aspect: design-tokens

schema_version: "1.0"

spec_anchor: "docs/00-design-system.md"

path_triggers:

\- "lib/core/theme/\*\*"

\- "lib/core/ui/\*\*"

\- "lib/features/\*\*"

\- "verifications/tier1/tokens/\*\*"

criteria:

\- id: TOK-01

constraint: must_have

tier: 1

verifier: verify_no_hardcoded_colors

question: "Are all UI screens and components free of hardcoded Color(0x...) or Colors.\* literals outside aegistill_tokens.dart?"

evidence_required: "Exit code 0 from dart run verifications/tier1/tokens/verify_no_hardcoded_colors.dart"

anti_gaming_note: "Scans raw AST/text tokens; rejects Color.fromARGB, Color.fromRGBO, and hex integer aliases."

\- id: TOK-07

constraint: must_have

tier: 1

verifier: verify_copy_hygiene

question: "Are all user-facing strings free of em-dashes (—) and USD (\$) currency symbols?"

evidence_required: "Exit code 0 from dart run verifications/tier1/tokens/verify_copy_hygiene.dart"

anti_gaming_note: "Scans lib/features/\*\* including Screen 06B Double-Entry Ledger rows."

# 5.4 Master Runner (verifications/tier1/run_tier1_local.dart) & Self-Test (verify_self_test.dart)

10. **Master Tier 1 Runner (run_tier1_local.dart)**:

- Inspects git diff --name-only when invoked with --aspect=changed, matches changed files against path_triggers in verifications/checklists/\*.yaml, and executes only the affected deterministic verifiers in parallel (typically \< 8 seconds).

- When invoked with --strict (pre-PR and CI), executes ALL Tier 1 rules (ARCH-01..08, TOK-01..08, FIN-01..07, DB-01..05, SEC-01..06, UI-03..05) sequentially or in parallel, prints a structured pass/fail ledger per Rule ID, and exits with code 1 on the first violation.

11. **Gate Self-Test (verify_self_test.dart)**:

- Modeled directly on expense-app/verifications/tier1/verify-self-test.mjs.

- Creates temporary synthetic violation fixtures in .tmp_self_test/ (a hardcoded Color(0xFF123456) in a feature screen, a double totalPrice in domain, a features/chaos_console import in main_production.dart, a DateTime.now() in FSM, an unapproved // ignore: comment, and an em-dash in UI copy), runs each verifier against the fixture, and asserts **every single verifier exits non-zero** before cleaning up .tmp_self_test/.

- This guarantees the verification gates themselves cannot silently rot or become no-ops over time.

# 5.5 Recommended AI Agent Build Order (With Mandatory Gate Checkpoints)

12. **Milestone 0 (Bootstrap & Gate First)**: Scaffold folders, lock pubspec.yaml, bundle fonts, write aegistill_tokens.dart + aegistill_theme.dart + verifications/tier1/\*\*. Run verify_self_test.dart -\> MUST pass before writing any screen.

13. **Milestone 1 (Core Primitives)**: Build all 20 primitives in lib/core/ui/primitives/ + 3 overlays in lib/core/ui/overlays/ with Alchemist golden tests. Run --aspect=design-tokens -\> MUST pass.

14. **Milestone 2 (Pure Domain, WAL & Ports)**: Implement MoneyIdr, DualClock, PaymentLegFsm, Drift/SQLCipher schema, and Hexagonal Ports + Mock HAL Adapters. Run --aspect=financial and --aspect=db-hal -\> MUST pass.

15. **Milestone 3 (Anchor Screen 02 -\> Screens 01, 03, 04, 05, 06)**: Build 02A–02I first, verify 1:1 goldens at 1180x820 and 390x844 against Stitch screen.png, then build 01, 03, 04, 05, and light-mode 06 (staging-only).

16. **Milestone 4 (Full Tier 1 + Tier 2 + Tier 3 Graduation)**: Run run_tier1_local.dart --strict, flutter test --tags golden, verify_prod_chaos_stripped.dart, and chaos_e2e_harness.dart across all 19 Failure Modes.
