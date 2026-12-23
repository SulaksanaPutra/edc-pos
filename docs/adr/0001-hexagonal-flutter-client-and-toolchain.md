# ADR-0001: Self-Contained Hexagonal Flutter Client & Toolchain Alignment

- **Status:** Accepted
- **Date:** 2026-12-23

## Context

AegisTill mPOS specifies enterprise resilience guarantees (encrypted SQLite WAL, monotonic FSM, split-tender compensation sagas, 3-way EOD reconciliation, and 19 edge failure modes) alongside external cloud gateways (Xendit, Midtrans, Stripe Terminal), a Cloud Backend-for-Frontend (BFF), and physical Smart EDC hardware (PAX A920 / Sunmi V2s).

Additionally, repository metadata had drifted across files:
- `AGENTS.md` and `docs/specs/09` pinned Flutter `3.27.x` (Dart `>=3.6.0`) via FVM and included Web alongside Android/iOS.
- `pubspec.yaml` and the active local development toolchain run Flutter `3.35.6` / Dart `^3.9.2` without FVM installed.

We needed to establish the exact repository runtime boundary, data provisioning strategy, target platforms, and toolchain baseline before writing application code.

## Decision

1. **Self-Contained Flutter mPOS Client with Hexagonal Ports:**
   - This repository delivers a **self-contained Flutter mPOS application** using **Hexagonal (Ports & Adapters) + Feature-First + BLoC** architecture (`lib/domain/` and `lib/ports/` remain 100% pure Dart with zero Flutter, Drift, Dio, or Adapter imports).
   - **Local Persistence is Real:** All transactional state runs on real **Drift + SQLCipher (AES-256)** with `PRAGMA journal_mode = WAL`, `PRAGMA synchronous = FULL`, and `PRAGMA foreign_keys = ON`.
   - **Staging Flavor (`lib/main_staging.dart`, `--dart-define=ENABLE_CHAOS=true`):** Wires deterministic **Simulated HAL** (`SimulatedHalEdcAdapter`, `SimulatedEscPosPrinterAdapter`), an **In-Process Sandbox Gateway Adapter** (simulating QRIS, E-Wallet, webhooks, late settlements, and acquirer clearing files), and `lib/features/chaos_console/`.
   - **Production Flavor (`lib/main_production.dart`, `--dart-define=ENABLE_CHAOS=false`):** Wires clean production port adapters (`CloudBffGatewayAdapter`, `PlatformChannelEdcAdapter`, `EscPosPrinterAdapter`, `PlatformAttestationAdapter`) ready for external BFF and PAX/Sunmi integration, with **zero** imports of `chaos_console` or `Simulated*`/`Mock*` adapters so tree-shaking strips 100% of chaos code.
2. **Locally Seeded Reference Data:**
   - Product catalog (Kala Roastery SKUs), terminal configuration (`AGT-9942`, `Kala Roastery`, `Reg 01`), and branch operator roster (with roles and salted 6-digit PIN hashes) are seeded into local Drift tables on first boot.
   - Local inventory stock decrementing is **disabled by default** (`inventoryTrackingEnabled = false`), though the schema retains a nullable `stockCount` column for future enablement.
3. **Target Platforms & Form Factors:**
   - **Android & iOS** are the primary targets (native SQLCipher AES-256 + Keystore/Keychain wrapping).
   - Both **`1180x820` Landscape Countertop Tablet** and **`390x844` Portrait Handheld Smart EDC** (PAX A920 / Sunmi V2s) responsive layouts are first-class and covered by Alchemist golden tests.
4. **SDK & Toolchain Alignment:**
   - Align the repository SDK pin to the local stable toolchain (**Flutter `3.35.x` / Dart `^3.9.2`**), updating `AGENTS.md` and `verifications/` scripts/docs so they run cleanly with plain `dart` / `flutter` (and remain compatible when invoked via `fvm` if present).

## Consequences

- **Positive:** Every one of the 19 failure modes, WAL crash recovery flows, double-entry ledger invariants, and EOD reconciliations can run deterministically offline/locally with zero cloud credentials, zero network flakiness, and zero secret-key leakage in mobile binaries.
- **Positive:** Swapping to a real Cloud BFF or physical PAX/Sunmi terminal requires zero changes to `lib/domain/`, `lib/ports/`, or `lib/features/`.
- **Tradeoff:** Production adapters (`CloudBffGatewayAdapter`, `PlatformChannelEdcAdapter`) depend on external BFF/native implementations configured at deployment time; they must remain complete, non-stubbed adapter implementations (no `TODO` / `UnimplementedError`) to satisfy `SEC-05`.
- **Follow-up:** Update `AGENTS.md` toolchain notes and wire `pubspec.yaml` dependencies + `packages/aegistill_lints` during the bootstrap spec.
