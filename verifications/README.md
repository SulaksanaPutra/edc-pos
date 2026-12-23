# AegisTill Deterministic Verification Gate

Drop this folder (along with `AGENTS.md` and `analysis_options.yaml`) into the root of your `aegistill_mpos` Flutter repository.

## Zero-Dependency Design
All Tier 1 Dart scripts use only `dart:io` and `dart:convert` so they run immediately via `dart run` (or `fvm dart run` when FVM is installed) with zero extra runtimes (no Node.js or Python required in developer or CI environments).

## Quick Start
1. Prove the gates work before writing application code:
   ```bash
   dart run verifications/tier1/verify_self_test.dart
   ```
2. Run the fast changed-file inner loop during development:
   ```bash
   dart run verifications/tier1/run_tier1_local.dart --aspect=changed
   ```
3. Run the full strict pre-PR gate:
   ```bash
   dart run verifications/tier1/run_tier1_local.dart --strict
   ```
