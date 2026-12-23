# ADR-0005: Deterministic Repository Documentation Tooling (ERD, API/Port Contracts, Module Map)

- **Status:** Accepted
- **Date:** 2026-12-23

## Context

At project inception, the repository has a complete 3-tier deterministic verification suite (`verifications/`) written in pure Dart (zero Node.js/Python/Graphviz runtime dependencies), but **no deterministic generators** for:
1. Database Entity-Relationship Diagrams (**ERD**),
2. **API & Hexagonal Port Contract** documentation, or
3. Static architecture **Module-Map** dependency graphs.

To prevent architecture diagrams and contract docs from drifting as features are implemented across specs and tickets, all three artifacts must be generated deterministically from source code and schemas.

## Decision

Adopt three pure-Dart, deterministic documentation generators aligned with the Flutter/Drift/Hexagonal stack:

| Category | Tool / Mechanism | Deterministic Command | Output Location |
|---|---|---|---|
| **ERD** | `drift_dev` schema dump + Dart Mermaid ERD generator (`tool/docs/generate_erd.dart`) | `dart run drift_dev schema dump lib/adapters/database/app_database.dart drift_schemas/ && dart run tool/docs/generate_erd.dart` | `docs/generated/erd.md` (and versioned `drift_schemas/drift_schema_v*.json`) |
| **API & Port Contracts** | Dart `analyzer` AST contract generator (`tool/docs/generate_port_contracts.dart`) + OpenAPI 3.1 Cloud BFF schema validator (`tool/docs/validate_openapi.dart`) | `dart run tool/docs/generate_port_contracts.dart && dart run tool/docs/validate_openapi.dart` | `docs/generated/port-contracts.md` and `docs/generated/bff-openapi.yaml` |
| **Module-Map** | Dart import-graph generator (`tool/docs/generate_module_map.dart`, sharing import-parsing logic with `verifications/tier1/arch/verify_layer_boundaries.dart`) | `dart run tool/docs/generate_module_map.dart` | `docs/generated/module-map.md` |

### Lifecycle & Execution Contract
- **Initialization Scope:** Setting up `tool/docs/*`, `drift_schemas/`, and the initial `docs/generated/bff-openapi.yaml` skeleton is explicitly **part of the first implementation spec** (bootstrap spec) — not executed during `/grill-with-docs`.
- **Deterministic Execution Cadence:** After each `/execute-spec` completes, all three generation/validation commands are executed deterministically so `docs/generated/erd.md`, `docs/generated/port-contracts.md`, `docs/generated/bff-openapi.yaml`, and `docs/generated/module-map.md` stay in lockstep with the codebase.
- **Determinism Requirements:** All generators MUST sort tables, columns, ports, methods, modules, and edges lexicographically and omit non-deterministic timestamps so re-running with unchanged source produces a zero-byte git diff.

## Consequences

- **Positive:** Zero extra external runtimes (no Python, Node.js, Java, or Graphviz binary installation needed on developer machines or CI runners), matching `verifications/README.md`'s pure-Dart design.
- **Positive:** Native GitHub-rendered Mermaid diagrams (`erDiagram` and `flowchart`) plus a machine-validated OpenAPI 3.1 contract for future Cloud BFF integration.
- **Tradeoff:** Maintaining small pure-Dart generator scripts under `tool/docs/` adds minor initial bootstrap work in the first spec, repaid on every subsequent spec through zero-drift generated documentation.
