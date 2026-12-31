# POS (`pos`)

POS Self-Healing Enterprise mPOS & EDC Orchestration Engine built with Flutter, BLoC, Drift/SQLCipher, and a Hexagonal (Ports & Adapters) architecture.

## Prerequisites

- **Flutter & Dart**: Dart SDK `^3.9.2` (see `pubspec.yaml`)
- **Target Platform**: Android or iOS device/emulator/simulator (uses native `sqlite3` / `sqlcipher_flutter_libs` via `package:drift/native.dart`)

Install dependencies:

```bash
flutter pub get
```

Verify a target device or emulator is available:

```bash
flutter devices
```

## Running the App

> **Note:** `lib/main.dart` is the default Flutter template placeholder. Always specify `-t lib/main_staging.dart` or `-t lib/main_production.dart`.
>
> `TENANT_ID` is mandatory (`default` or `lumina`). Each build serves one tenant; without it the app only shows a setup message.

### Staging (Recommended for Local Development & QA)

`lib/main_staging.dart` wires `registerStagingDependencies()` (`lib/core/di/staging_di_registrar.dart`), which provides:

- In-memory Drift database (`NativeDatabase.memory()`) synced from `BFF_BASE_URL` via `BffSyncAdapter` (e.g., local Mockoon server from `tools/mockoon/bff_mockoon.json`)
- Simulated EDC, ESC/POS printer, payment gateway, attestation, and connectivity adapters
- `FakeDualClock`
- Staging `/chaos` route (`Chaos Console`), enabled by default in non-release builds (`ENABLE_CHAOS` defaults to `true`)

```bash
flutter run -t lib/main_staging.dart --dart-define=TENANT_ID=default
```

To run staging with chaos injection disabled:

```bash
flutter run -t lib/main_staging.dart --dart-define=TENANT_ID=default --dart-define=ENABLE_CHAOS=false
```

### Production

`lib/main_production.dart` wires `registerProductionDependencies()` (`lib/core/di/production_di_registrar.dart`), which uses SQLCipher-encrypted storage (`pos_production.sqlite`), platform/Cloud BFF adapters, `SystemDualClock`, and strips `chaos_console` and all simulated adapters.

```bash
flutter run -t lib/main_production.dart --dart-define=TENANT_ID=default --dart-define=ENABLE_CHAOS=false
```

Build a release APK:

```bash
flutter build apk --release -t lib/main_production.dart --dart-define=TENANT_ID=default --dart-define=ENABLE_CHAOS=false
```

## Project Structure

- `lib/domain/` & `lib/ports/` — Pure Dart domain logic, FSMs, and port interfaces
- `lib/adapters/` — Concrete database, EDC, gateway, printer, and security adapters
- `lib/core/` — Dependency injection, routing (`lib/core/routing/routes.dart`), theme tokens, and shared UI
- `lib/features/` — Feature modules:
  - `boot_shift` (`/boot`)
  - `pos_register` (`/register`)
  - `payment_execution` (`/payment`)
  - `receipt_offline` (`/receipt`)
  - `supervisor_console` (`/supervisor`)
  - `chaos_console` (`/chaos`, staging-only)

## Testing & Verification

Run standard Flutter tests and static analysis:

```bash
flutter analyze
flutter test
```

For the full deterministic Tier 1 & Tier 2 verification gates (architecture, design tokens, financial invariants, security, coding style, golden tests, and production chaos-strip audit), see [AGENTS.md](AGENTS.md) and [verifications/README.md](verifications/README.md):

```bash
dart run verifications/tier1/run_tier1_local.dart --strict
dart run verifications/tier1/verify_self_test.dart
dart run verifications/tier2/golden_audit_runner.dart
```

Run this once after cloning so that `git push` runs the Tier 1 gate first (about 2 minutes):

```bash
./tools/run.sh install-hooks
```
