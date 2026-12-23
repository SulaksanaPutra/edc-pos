# AGENTS.md — AegisTill mPOS Engineering & Verification Contract

This file is the machine-checked operational contract for AI coding agents and human engineers working on AegisTill mPOS (Flutter 3.35.x / Dart `^3.9.2`). Every path, command, and rule ID below is verified by `ARCH-08`, `ARCH-09` (`verifications/tier1/arch/check_agents_md_drift.dart`).

## Mandatory Verification Commands

Commands run directly with plain `dart` / `flutter` (and remain compatible when prefixed with `fvm` if FVM is installed).

```bash
# 1. Fast inner loop (routes only changed files via verifications/checklists/*.yaml)
dart run verifications/tier1/run_tier1_local.dart --aspect=changed

# 2. Targeted aspect run: architecture | coding-style | design-tokens | financial-invariants | db-hal | security | ui-ux
dart run verifications/tier1/run_tier1_local.dart --aspect=design-tokens

# 3. Full pre-PR Tier 1 deterministic gate (mirrors CI; zero warnings allowed)
dart run verifications/tier1/run_tier1_local.dart --strict

# 4. Self-test proving every deterministic gate catches synthetic violations
dart run verifications/tier1/verify_self_test.dart

# 5. Tier 2 Visual 1:1 Golden Gate (1180x820 + 390x844, NO --update-goldens in CI!)
dart run verifications/tier2/golden_audit_runner.dart

# 6. Tier 2 Production Binary Chaos-Strip Audit
flutter build apk --release -t lib/main_production.dart --dart-define=ENABLE_CHAOS=false
dart run verifications/tier2/verify_prod_chaos_stripped.dart --apk=build/app/outputs/flutter-apk/app-release.apk
```

## Non-Negotiable Architecture & Product Invariants

1. **Hexagonal + Feature-First + BLoC**: `lib/domain/` and `lib/ports/` are 100% pure Dart (zero Flutter, Drift, Dio, or Adapter imports).
2. **Design Tokens & Stitch Typography Only (`ADR-0002`)**: All colors, radii, spacing, and typography live in `lib/core/theme/aegistill_tokens.dart` and `lib/core/theme/aegistill_theme.dart`. Canonical bundled fonts are `Alata` (`AegisDisplay`), `Instrument Sans` (`AegisSans`), and `Source Code Pro` (`AegisMono`).
3. **Intentional Light-Mode Console (Screen 06)**: `lib/features/chaos_console/` MUST use light-mode surfaces (`AegisColors.surface` / `AegisColors.surfaceSubtle`), include a `← Register` back control, wrap the 06B ledger in horizontal scroll protection, and be 100% stripped from `lib/main_production.dart`.
4. **IDR-Only Integer Money**: All monetary fields use `int` (int64 minor units) or `MoneyIdr`. Zero `double`/`num` money types and zero USD (`$`) currency strings.
5. **Dual Clock**: All TTLs and FSM expiries use `DualClock.monotonicMs` (zero `DateTime.now()` in `lib/domain/fsm/`).

## Enforced Rule Registry (49 Rules)

- **Architecture (`verifications/checklists/architecture.yaml`)**: `ARCH-01`, `ARCH-02`, `ARCH-03`, `ARCH-04`, `ARCH-05`, `ARCH-06`, `ARCH-07`, `ARCH-08`, `ARCH-09`
- **Design Tokens (`verifications/checklists/design-tokens.yaml`)**: `TOK-01`, `TOK-02`, `TOK-03`, `TOK-04`, `TOK-05`, `TOK-06`, `TOK-07`, `TOK-08`
- **Financial Invariants (`verifications/checklists/financial-invariants.yaml`)**: `FIN-01`, `FIN-02`, `FIN-03`, `FIN-04`, `FIN-05`, `FIN-06`, `FIN-07`
- **Database & HAL (`verifications/checklists/db-hal.yaml`)**: `DB-01`, `DB-02`, `DB-03`, `DB-04`, `DB-05`
- **Security & Anti-Slop (`verifications/checklists/security.yaml`)**: `SEC-01`, `SEC-02`, `SEC-03`, `SEC-04`, `SEC-05`, `SEC-06`
- **UI/UX & Goldens (`verifications/checklists/ui-ux.yaml`)**: `UI-01`, `UI-02`, `UI-03`, `UI-04`, `UI-05`, `UI-06`
- **Rigid Coding Style (`verifications/checklists/coding-style.yaml`)**: `STY-01`, `STY-02`, `STY-03`, `STY-04`, `STY-05`, `STY-06`, `STY-07`, `STY-08`
