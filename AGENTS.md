# AGENTS.md — POS Engineering & Verification Contract

This file is the machine-checked operational contract for AI coding agents and
human engineers working on POS (Flutter 3.35.x / Dart >=3.9.2). Every path,
command, and rule ID below is verified by `ARCH-08`
(`verifications/tier1/arch/verify_agents_md_drift.dart`).

## Mandatory Verification Commands

```bash
# 1. Inner loop (checks for files changed since main; files no checklist covers run everything)
dart run verifications/tier1/run_tier1_local.dart --aspect=changed

# 2. Targeted aspect run: architecture | coding-style | design-tokens | financial-invariants | db-hal | security | ui-ux
dart run verifications/tier1/run_tier1_local.dart --aspect=design-tokens

# 3. Full pre-PR Tier 1 deterministic gate (also run by the pre-push hook and CI; zero warnings allowed)
dart run verifications/tier1/run_tier1_local.dart --strict

# 4. Self-test proving every deterministic gate catches synthetic violations
dart run verifications/tier1/verify_self_test.dart

# 5. Tier 2 Visual 1:1 Golden Gate (1180x820 + 390x844, NO --update-goldens in CI!)
dart run verifications/tier2/golden_audit_runner.dart

# 6. Tier 2 Production Binary Chaos-Strip Audit
flutter build apk --release -t lib/main_production.dart --dart-define=TENANT_ID=default --dart-define=ENABLE_CHAOS=false
dart run verifications/tier2/verify_prod_chaos_stripped.dart --apk=build/app/outputs/flutter-apk/app-release.apk

# 7. Tier 3 failure scenarios (power loss, late QR payments, unplugged terminal, and more)
dart run verifications/tier3/run_chaos_scenarios.dart
```

Tier 1 exit codes: `0` pass, `1` a check failed, `2` bad arguments or checklists
(including zero checks selected), `3` partial `--static-only` run. Do not report
a pass without exit code `0`. Do not treat exit code `3` as a pass. Raw output of
every check is in `build/tier1/tier1_raw.log`. Do not lower a rule's tier to skip
it; `lowerTierRuleIds` in `verifications/tier1/lib/gate_utils.dart` lists the only
rules outside Tier 1.

Outside CI the gate runs one check at a time at low priority, with two test
workers. A test file already covered by `ARCH-17` or `ARCH-18` is not run twice.

Do not overload the developer's machine. Run one heavy job at a time: never run
a gate, the self-test, a test suite, or an app build while another one is
running, or while a simulator or emulator is running. Shut down the simulator,
the mock server, and anything else you started before you run a gate.

The gate can run automatically in two places:

- `tools/hooks/pre-push` runs `--strict` on the commits being pushed. Install it
  once per clone with `./tools/run.sh install-hooks`. Do not bypass it with
  `git push --no-verify` unless the user asks.
- `.github/workflows/tier1.yml` runs `--strict` and the self-test on every pull
  request and on `main`.

## Non-Negotiable Architecture & Product Invariants

1. **Hexagonal + Feature-First + BLoC**: `lib/domain/` and `lib/ports/` are 100%
   pure Dart (zero Flutter, Drift, Dio, or Adapter imports).
2. **Design Tokens Only**: All colors, radii, spacing, and typography live in
   `lib/core/theme/tokens.dart`, `lib/core/theme/pos_palette.dart`, and
   `lib/core/theme/theme.dart`. A tenant overrides any of them with a
   `PosTokenSet` in its `*_profile.dart`. The app entrypoint activates it once
   with `PosTokenResolver.activate` before `runApp`, so token values are not
   `const`.
3. **Intentional Light-Mode Console (Screen 06)**: `lib/features/chaos_console/`
   MUST use light-mode surfaces (`PosColors.surface` /
   `PosColors.surfaceSubtle`), include a `← Register` back control, wrap the 06B
   ledger in horizontal scroll protection, and be 100% stripped from
   `lib/main_production.dart`.
4. **Integer Money, Store Currency From the Backend**: All monetary fields use
   `int` (int64 minor units) or `Money`, which always carries its `Currency`.
   Zero `double`/`num` money types. Currency, tax, cash rounding, cash
   suggestions, and offline limits come from `moneySettings` in
   `/v1/terminal/config`, cached in SQLite. Never hardcode them or fall back to
   a default: `StoreSettingsGate` blocks sales until they are loaded.
5. **Dual Clock**: All TTLs and FSM expiries use `DualClock.monotonicMs` (zero
   `DateTime.now()` in `lib/domain/**` and `lib/adapters/**` except
   `SystemDualClock`).
6. **Zero Technical Jargon in UI/UX**: Cashier, supervisor, and customer-facing
   copy must use plain language (e.g., "first payment" / "second payment", never
   `Leg 1`/`Leg 2`, `WAL`, `FM-0x`, raw error codes, or
   `webhook`/`settlement`/`intent`/`gateway`).
7. **Canonical Test Taxonomy (`ARCH-09`)**: `test/` contains only
   `test/unit/`, `test/widget/`, `test/golden/`, and `test/integration/`, plus
   root harness files `test/flutter_test_config.dart` and
   `test/qa_screenshot_capture_test.dart`.

## Enforced Rule Registry (50 Rules)

- **Architecture (`verifications/checklists/architecture.yaml`)**: `ARCH-01`,
  `ARCH-02`, `ARCH-03`, `ARCH-04`, `ARCH-05`, `ARCH-06`, `ARCH-07`, `ARCH-08`,
  `ARCH-09`, `ARCH-10`, `ARCH-11`, `ARCH-12`, `ARCH-13`, `ARCH-14`
- **Design Tokens (`verifications/checklists/design-tokens.yaml`)**: `TOK-01`,
  `TOK-02`, `TOK-03`, `TOK-04`, `TOK-05`, `TOK-06`, `TOK-07`, `TOK-08`
- **Financial Invariants
  (`verifications/checklists/financial-invariants.yaml`)**: `FIN-01`, `FIN-02`,
  `FIN-03`, `FIN-04`, `FIN-05`, `FIN-06`, `FIN-07`
- **Database & HAL (`verifications/checklists/db-hal.yaml`)**: `DB-01`, `DB-02`,
  `DB-03`, `DB-04`, `DB-05`, `DB-06`
- **Security & Anti-Slop (`verifications/checklists/security.yaml`)**: `SEC-01`,
  `SEC-02`, `SEC-03`, `SEC-04`, `SEC-05`, `SEC-06`
- **UI/UX & Goldens (`verifications/checklists/ui-ux.yaml`)**: `UI-01`, `UI-02`,
  `UI-03`, `UI-04`, `UI-05`, `UI-06`
- **Rigid Coding Style (`verifications/checklists/coding-style.yaml`)**:
  `STY-01`, `STY-02`, `STY-03`, `STY-04`, `STY-05`, `STY-06`, `STY-07`, `STY-08`

`DB-02` requires every card or gateway charge to be saved locally first. It has
no exceptions. Do not add any.

`ARCH-08` fails when a verifier or a checklist trigger names a `lib/` path that
does not exist. When you move a file, update the rules that name it.

Any new route is denied by default: `AppRouteCoordinator.evaluateAccessRedirect`
lets only `Routes.openRoutes` through without supervisor access. Do not add a
route to `openRoutes` unless guests may see it.

## Hardened Coding-Sense Tier 1 Gates (Additive Deterministic Rules)

- **STY-09** (`verifications/tier1/style/verify_bloc_async_emit_guard.dart`):
  Every `emit()` after `await` in `*_bloc.dart` / `*_cubit.dart` must be guarded
  by `isClosed`.
- **STY-10** (`verifications/tier1/style/verify_error_handling_hygiene.dart`):
  Bans silent empty `catch (...) {}` blocks, catch-all blocks that end by
  returning a default value (`0`, `null`, `false`, `[]`), any catch in
  `lib/adapters/database/**` that does not surface the error, and synchronous
  `throw` inside non-`async*` `Stream`-returning methods.
- **STY-11** (`verifications/tier1/style/verify_no_hardcoded_runner_pass.dart`):
  Bans hardcoded `const` `passed: true` result lists in `*_runner.dart` files.
- **FIN-08**
  (`verifications/tier1/financial/verify_variance_abs_aggregation.dart`):
  Requires `.varianceMinor.abs()` wherever variances are added (`+`, `+=`,
  folds) so opposite-sign rail discrepancies cannot cancel to `0`.
- **SEC-07** (`verifications/tier1/security/verify_chaos_release_lock.dart`):
  Requires `!kReleaseMode &&` in the same expression as every `ENABLE_CHAOS`
  check in `lib/**`.
- **UI-07** (`verifications/tier1/ui/verify_form_field_key_stability.dart`):
  Bans a volatile `ValueKey` paired with `initialValue` on any `*Field` widget
  (prevents focus/cursor drop on keystroke). Keys must be constant or built from
  an ID.
- **UI-08** (`verifications/tier1/ui/verify_tablet_taste_and_copy.dart`):
  Enforces modal soft-keyboard `viewInsets` handling, bans internal jargon
  (`WAL`, `FM-0x`, leg numbers, `webhook`, `settlement`, `intent`, `gateway`) in
  every UI string outside `chaos_console/`, and enforces `PosSegmentedControl`
  tab uniformity.
- **FIN-09**
  (`verifications/tier1/financial/verify_positive_monetary_guards.dart`):
  Requires a `<= 0`, `!isPositive`, or `requirePositive` guard for every amount
  parameter of public money functions (`execute*`, `evaluate*`, `authorize*`,
  `capture*`, `refund*`, `void*`, and similar) in `lib/domain/**` and feature
  `application/`.
- **FIN-10**
  (`verifications/tier1/financial/verify_money_value_object.dart`): Enforces
  the multi-currency `Money` value object instead of raw `int *Minor` or legacy
  `MoneyIdr` in `lib/domain/**` and `lib/ports/**` (excluding `money.dart` and
  `money_formatter.dart`).
- **SEC-08**
  (`verifications/tier1/security/verify_uuid_case_normalization.dart`): Requires
  `.toLowerCase()` normalization of every key used in a case-insensitive UUID
  lookup or insert.
- **STY-12**
  (`verifications/tier1/style/verify_single_idempotency_resolution.dart`):
  Requires single `idempotencyKey` resolution per gateway request: header and
  body take the same variable, never a call.
- **STY-13** (`verifications/tier1/style/verify_no_inline_comments.dart`): Bans
  all comments (`//`, `///`, `/* ... */`) across every Dart file in the
  repository outside excluded hidden (`.*`) and `build/` directories (allows
  only `SEC-04`-governed ignore directives).
- **STY-14** (`verifications/tier1/style/verify_glados_pbt.dart`): Requires all
  `*_pbt_test.dart` files to use `package:glados/glados.dart` and bans
  `flutter_test` imports and manual `Random()` loops.
- **STY-15** (`verifications/tier1/style/verify_entity_json_consistency.dart`):
  Requires domain entities in `lib/domain/entities/**` with `fromJson` to also
  define `toJson()`, use top-level `T _req<T>()`, avoid static
  `_require*`/`_optional*` JSON helpers, and use `camelCase` JSON keys
  (mapping any `snake_case` wire keys in the adapter layer).
- **STY-16** (`verifications/tier1/style/verify_id_generation_policy.dart`):
  Bans insecure `Random()` and counter `.toString().padLeft()` ID templates in
  production `lib/domain/**` and `lib/adapters/**`, reserves `Random.secure()`
  for cryptographic key stores (`sqlcipher_key_store_adapter.dart`), and allows
  deterministic counters only in `sandbox_*.dart` and `simulated_*.dart`.
- **STY-17** (`verifications/tier1/style/verify_state_class_conventions.dart`):
  Requires all classes in `*_state.dart` to be `final class` (or
  `sealed class`) extending `Equatable`.
- **STY-18** (`verifications/tier1/style/verify_entity_conventions.dart`):
  Requires all domain entities in `lib/domain/entities/**` to be `final class`
  extending `Equatable`.
- **UI-09** (`verifications/tier1/ui/verify_input_field_primitives.dart`): Bans
  raw `TextField(` and `TextFormField(` outside `lib/core/ui/primitives/` so all
  inputs use `PosTextField` / `PosSearchField`.
- **UI-10** (`verifications/tier1/ui/verify_rounded_outline_icons.dart`): Bans
  Material `Icons.*` and `CupertinoIcons.*` in `lib/**` so all icons use rounded
  outline `LucideIcons.*`.
- **UI-11** (`verifications/tier1/ui/verify_container_text_length.dart`): Bans
  overly long `Text` literals inside fixed-width `SizedBox` containers based on
  font size, text length, and container width.
- **UI-12** (`verifications/tier1/ui/verify_layout_composition.dart`): Enforces
  standardized UI/UX composition in `lib/features/**` (bans floating `PosIconBadge`
  stacked directly above `PosCalloutBanner`, raw
  `Dialog`/`AlertDialog`/`SimpleDialog`/`showDialog`/`showModalBottomSheet`, raw
  `ElevatedButton`/`FilledButton`/`OutlinedButton`, raw
  `Card`/`ListTile`/`Scaffold`, and hand-rolled `BoxDecoration`
  `Radii.pillRadius` badges) and bans raw
  `Dialog`/`AlertDialog`/`SimpleDialog`/`showDialog`/`showModalBottomSheet` in
  `lib/core/routing/**` (use `PosModalSheet.show/present`, `PosSlideOverDrawer.show`,
  or `PosAnchoredPopover.show/present`).
- **DB-06** (`verifications/tier1/db/verify_no_insert_or_replace.dart`): Bans
  `INSERT OR REPLACE` in `lib/adapters/database/**` so all SQLite upserts use
  FK-safe `INSERT INTO ... ON CONFLICT(...) DO UPDATE SET ...`.
- **DB-07** (`verifications/tier1/db/verify_read_before_write_tx.dart`):
  Requires DAO `resume*` transactions to load the target row and check it for
  `null` before inserting companion rows.
- **DB-08**
  (`verifications/tier1/db/verify_adapter_stream_and_bff_hygiene.dart`):
  Requires non-null `Dio` with zero fake offline fallbacks in all adapters,
  `Future<void> dispose();` on all stream-exposing ports, `dispose()` instead of
  `close()` on adapters, and `.broadcast()` on instance-field `StreamController`
  declarations.
- **DB-09**
  (`verifications/tier1/db/verify_drift_orm_and_dao_layering.dart`):
  Requires `@DriftDatabase(tables: [...])` on `PosDatabase` (zero empty
  `allTables`), Drift ORM query builders instead of raw SQL in non-pragma DAOs, no
  `CustomExpression` or raw executor calls anywhere in `lib/**`,
  and direct DAO-to-Port implementation with zero pass-through
  `*RepositoryImpl` wrappers.
- **UI-13** (`verifications/tier1/ui/verify_screen_composition_rules.dart`):
  Enforces systemic screen and modal layout discipline in `lib/features/**`
  (bans ad-hoc `Spacing.tabletBreakpoint` arithmetic offsets, double-nested
  `PosModalSheet`, and redundant `SingleChildScrollView` inside
  `PosModalSheet.child`).
- **UI-14** (`verifications/tier1/ui/verify_empty_state_consistency.dart`):
  Enforces consistent `PosEmptyState` vertical centering in `lib/features/**`
  (requires `fillViewport:` on `PosSlideOverDrawer` containing `PosEmptyState`, bans
  wrapping `PosEmptyState` in `Column(mainAxisSize: MainAxisSize.min)` inside
  `PosSlideOverDrawer`, and bans `PosEmptyState` inside `SingleChildScrollView`).
- **UI-15** (`verifications/tier1/ui/verify_no_hardcoded_dynamic_data.dart`):
  Bans hardcoded dynamic data in `lib/features/**/presentation/**` outside
  `chaos_console/` (bans formatted price literals, `CatalogCategory` UI
  maps/`values` iteration, constructors of any domain entity in widgets,
  `dummy`/`mock`/`fixture`/`sample` data, and names from the mock backend).
- **UI-16** (`verifications/tier1/ui/verify_screenshot_coverage.dart`): Enforces
  deterministic screenshot coverage and manifest bijection across
  `tools/screenshots.sh`, `tools/screenshot_manifest.txt`,
  `test/qa_screenshot_capture_test.dart`, all presentation surface files, and
  every `SupervisorElevationModal` call-site title in `lib/core/routing/`.
  Paths must follow `screenshots/<tenant>/<area>/<screen>/<name>.png`.
- **UI-17** (`verifications/tier1/ui/verify_modal_barrier_dismissible.dart`):
  Bans `true` or negated values, and nullable/true defaults, for
  `barrierDismissible`, `isDismissible`, and `enableDrag` everywhere in `lib/`
  (popovers must use entrance-guarded `_PopoverDismissBarrier`, not raw
  `barrierDismissible: true`).
- **UI-18**
  (`verifications/tier1/ui/verify_keyboard_inset_surface_integrity.dart`): Bans
  raw `viewInsets`/`viewInsetsOf` in `lib/features/**` (use
  `PosFocusScopedKeyboardPadding`) and bans wrapping panel surfaces
  (`DecoratedBox`/`Container`/`Material`) inside keyboard-inset padding anywhere
  in `lib/**`.
- **UI-19**
  (`verifications/tier1/ui/verify_smooth_motion_transitions.dart`): Bans raw
  `showDialog` in `lib/core/ui/overlays/` and `lib/core/ui/shells/`, requires
  `transitionDuration`/`transitionBuilder`/`CurvedAnimation` on
  `showGeneralDialog`, `sheetAnimationStyle` on `showModalBottomSheet`, explicit
  curves and non-zero durations on implicit animations, and `AnimatedPadding`
  for keyboard `viewInsets` padding.
- **UI-20** (`verifications/tier1/ui/verify_mode_policy_boundary.dart`): Bans
  ad-hoc `isSelfCheckout`/`isCashierAdmin`/`isGuestSelfCheckout` and any
  `AccessMode` comparison, `case`, or `switch` inside
  `lib/features/**/presentation/widgets/**` (excluding `*_screen.dart`) so mode
  differences resolve once through a capability policy (e.g.
  `RegisterModePolicy`), and bans `IconButton` with `BoxConstraints()` without
  `MaterialTapTargetSize.shrinkWrap` to prevent row-height drift.
- **UI-21** (`verifications/tier1/ui/verify_toast_feedback.dart`): Bans
  `ScaffoldMessenger` and `SnackBar` across `lib/` so all transient feedback
  uses `PosToast.show(...)`.
- **UI-22** (`verifications/tier1/ui/verify_tap_target_primitives.dart`): Bans
  raw `TextButton`, `IconButton`, `GestureDetector`, and `InkWell` in
  `lib/features/**` in favor of `PosTextButton`, `PosIconButton`, and
  `PosPressable`.
- **UI-23** (`verifications/tier1/ui/verify_overlay_consistency.dart`): Confines
  `showGeneralDialog` and `showModalBottomSheet` strictly to
  `lib/core/ui/overlays/` and enforces a single `showGeneralDialog` path per
  overlay class (`.show()` delegates to `.present()`).
- **UI-24** (`verifications/tier1/ui/verify_responsive_breakpoint_helper.dart`):
  Bans inline `Spacing.tabletBreakpoint` comparisons outside
  `pos_responsive_scaffold.dart` so all responsive checks use
  `PosResponsiveScaffold.isTabletWidth(...)`.
- **UI-25** (`verifications/tier1/ui/verify_ui_naming_conventions.dart`):
  Enforces `pos_*` filenames and `Pos*` declarations across
  `lib/core/ui/{primitives,overlays,layout}/` and bans `pos_*` feature
  directories, filenames, and `Pos*` declarations in `lib/features/**`.
- **TOK-09** (`verifications/tier1/tokens/verify_icon_size_tokens.dart`): Bans
  raw numeric `size:` on `Icon(...)` and `iconSize:` literals in `lib/**` so all
  icon sizes use `PosIconSize.*`.
- **TOK-10** (`verifications/tier1/tokens/verify_typography_pairings.dart`):
  Enforces container-size typography pairing rules by filename (bans
  `display*`/`headlineLg` in compact controls/rows/tiles except the hero size of
  a `*_badge`, bans `display*`+`headlineLg` mixing in one file, restricts
  `overline` to `PosSettingsGroup`, bans `bodyMd`/`overline` in
  `*_button.dart`).
- **TOK-11** (`verifications/tier1/tokens/verify_spacing_tokens.dart`): Enforces
  `Spacing.*` tokens for all visual gaps, `EdgeInsets.*`, and
  `spacing`/`runSpacing` literals in `lib/**` (excludes `scrollPadding` keyboard
  clearance).
- **TOK-12**
  (`verifications/tier1/tokens/verify_semantic_container_pairs.dart`): Enforces
  matching semantic tones between containers (`*Container`, `primary`, `error`)
  and their text, icon, and border colors.
- **ARCH-15** (`verifications/tier1/arch/verify_capability_guest_access.dart`):
  Requires `PosCapability` to declare `Set<AccessMode> get allowedAccessModes;`,
  every shared and tenant capability to override it, and `lib/core/**` to
  enforce it.
- **ARCH-16** (`verifications/tier1/arch/verify_tenant_id_required.dart`): Bans
  any default tenant fallback for `TENANT_ID` in `lib/**` and `tools/run.sh`.
- **ARCH-17** (`flutter test test/unit`): Do not merge with any failing unit
  test. The whole directory runs, not a hand-picked list.
- **ARCH-18** (`flutter test test/widget`): Do not merge with any failing widget
  test. The whole directory runs, not a hand-picked list.
- **FIN-11**
  (`verifications/tier1/financial/verify_strict_payload_parsing.dart`): Bans
  turning negative `*Minor` amounts into `0` and dropping malformed entries with
  `whereType<Map...>` in domain and adapter code.
- **FIN-12**
  (`verifications/tier1/financial/verify_store_money_source.dart`): Bans
  hardcoded currency codes, symbols, tax rates, rounding steps, cash
  suggestions, offline limits, and setting fallbacks in `lib/**`, and currency
  text in `tools/simulator/**`. Requires `StoreSettingsGate` in `PosApp` and
  complete `moneySettings` in every mock terminal config.
- **FIN-13**
  (`verifications/tier1/financial/verify_abandoned_payment_cancel.dart`):
  Requires every Bloc or Cubit that starts a card or code payment to cancel it at
  the terminal or bank from its cancel handler and from `close()`, and bans
  `onCancel` callbacks that only change screens in files that use payment ports.
  Payments started through a helper class count too.
- **FIN-14**
  (`verifications/tier1/financial/verify_backend_commission.dart`): Bans
  commission rates, arithmetic on commission values (sums included), and written
  commission amounts in `lib/**`. The backend calculates commission and its
  totals; the app only shows them.
- **SEC-09** (`flutter test test/widget/tenant_guest_access_test.dart`):
  Requires split payment and cash to be unavailable to self-checkout guests and
  resellers for every registered tenant.
- **SEC-10**
  (`verifications/tier1/security/verify_access_mode_allow_list.dart`): Bans
  negated self-checkout, guest, and reseller checks, and catch-all cases in
  `AccessMode` switches, in `lib/**`. Name who may use a feature
  (`isCashierAdmin`, `allowedAccessModes`) so a new mode starts with no access.
- **DB-10** (`verifications/tier1/db/verify_bff_error_copy.dart`): Bans raw
  `DioException` text in every adapter, in `catch` blocks and in functions that
  take the exception.
- **UI-26** (`verifications/tier1/ui/verify_tender_key_consistency.dart`):
  Requires `tender-option-*` keys in `test_e2e/**` to match real payment rails.
- **UI-27** (`verifications/tier1/ui/verify_localized_copy.dart`): Bans
  hardcoded user-facing text in `lib/features/**/presentation/**` (except
  `chaos_console/`), `lib/core/routing/**`, and `lib/core/ui/**`. Add text to
  `lib/core/copy/strings/` in English and Indonesian and read it with
  `context.strings`. Indonesian may keep the English term, see
  `docs/glossary.md`. No file is exempt: `_neverRenderedText` in the verifier
  lists exact internal strings only.
- **ARCH-19** (`verifications/tier1/arch/verify_route_constants.dart`): Bans quoted route paths outside `lib/core/routing/routes.dart` (adapter API paths excluded).
- **ARCH-20** (`verifications/tier1/arch/verify_di_port_registration.dart`): Bans concrete `*Adapter` registration types and port implementations declared in `lib/core/di/**`.
- **STY-19** (`verifications/tier1/style/verify_enum_wire_serialization.dart`): Requires every enum in `lib/domain/enums/**` to declare `wireValue` and `static fromWireValue`.
- **STY-20** (`verifications/tier1/style/verify_bloc_event_naming.dart`): Requires every BLoC event subclass in `*_event.dart` to start with the first word of its sealed base class.
- **STY-21** (`verifications/tier1/style/verify_static_only_class_declaration.dart`): Requires every static-only class in `lib/**` to be `abstract final class` with no private constructor.
- **STY-22** (`verifications/tier1/style/verify_application_class_modifiers.dart`): Requires every class in `lib/features/**/application/` to be `final`, `sealed`, or an interface.
- **TOK-13** (`verifications/tier1/tokens/verify_motion_and_shadow_tokens.dart`): Bans `ListenableBuilder`, `BoxShadow(` outside `tokens.dart`, and raw transition `Duration` values in routing, overlays, shells, and feature presentation.
- **STY-23** (`verifications/tier1/style/verify_shared_formatting.dart`): Bans two-digit `padLeft` and hand-rolled leading-zero stripping outside `lib/core/utils/`.
- **UI-28** (`verifications/tier1/ui/verify_screen_file_placement.dart`): Requires `*_screen.dart` files in `presentation/screens/` (and only those there) and bans `*_shell.dart`/`*_cockpit.dart` in features.
- **STY-24** (`verifications/tier1/style/verify_widget_decomposition.dart`): Bans `_build*` widget helper methods (transition builders excepted) and hand-written `part` files in `lib/**`.
- **TOK-14** (`verifications/tier1/tokens/verify_token_resolver.dart`): Tenants only override design tokens that exist in `PosTokenSet`, inside their `*_profile.dart`. Bans tenant-made tokens. To add a token, add it to `lib/core/theme/tokens.dart` for every tenant first. Every token must read `PosTokenResolver`, and `lib/main*.dart` must activate the tenant's tokens before `PosApp`.
- **ARCH-21** (`verifications/tier1/arch/verify_tenant_component_interface.dart`): Every tenant component must follow the interface of the default component it replaces: the same contracts, and the same inputs for the widget it draws. A tenant cannot add a component that has no default.
- **ARCH-22** (`verifications/tier1/arch/verify_doc_consistency.dart`): Validates checklist `spec_anchor` paths exist on disk, rejects duplicate `docs/specs/` numeric prefixes and multiple active `docs/design/*.md` docs (non-canonical docs must carry a `Status: Superseded` header with a valid replacement link in the first 10 lines), and cross-checks canonical design doc palette hexes, font families, and Screen 06 light mode against `lib/core/theme/`.

Rules scoped to `lib/{features,domain,ports,adapters}/**` also apply to the
mirrored `lib/tenants/*/{features,domain,ports,adapters}/**` folders through
`listDartFiles` in `verifications/tier1/lib/gate_utils.dart`.
