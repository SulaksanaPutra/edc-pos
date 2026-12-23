# ADR-0004: Canonical Payment FSM, Recovery Timers, RBAC/PIN Lockout & Chaos Scope

- **Status:** Accepted
- **Date:** 2026-12-23

## Context

The initial specs and Stitch mockups contained conflicting state-machine and security rules:
- Two incompatible FSM definitions (`Spec 00` 7-state vs. `Spec 07` 10-state where `PAID -> SETTLED` inadvertently blocked pre-settlement Void).
- Divergent timers: QRIS expiry (`120s` vs. `5m`), Boot Recovery bypass (`8s` vs. `15s` vs. immediate), and Split-Tender Leg 2 decline (120s grace vs. immediate automatic reversal).
- Three conflicting PIN lockout ladders (`Specs 00, 01, 05`) and ambiguous RBAC gating for Supervisor Console and Staging Chaos Console.
- Ambiguous shift custody for `Lock Terminal / Switch Cashier` (`02I`) and `Held Orders` (`02F`).
- Mismatched Chaos Console fault counts (`12` in Stitch vs. `14` in `Spec 06` vs. `19` in `Spec 00`) and unsafe `exit(0)` hard-crash calls inside automated tests.

## Decision

1. **Canonical 10-State Monotonic `PaymentLegState` FSM:**
   - Adopt `Spec 07`'s 10-state ranked FSM (`INITIATED(0)`, `IN_FLIGHT(10)`, `HELD(20)`, `UNKNOWN_TIMEOUT(20)`, `COMPENSATING(40)`, `PAID(50)`, `SETTLED(100)`, `REVERSED(100)`, `FAILED(100)`, `EXPIRED(100)`) with strictly increasing `serverEventSeq`.
   - **Pre-settlement Void:** Explicitly permit `PAID -> REVERSED` **only** when `shift.batchStatus == OPEN`.
   - **Post-settlement Refund:** Keep `SETTLED` immutable/terminal; execute partial or full refunds by appending `RefundRecord` + balanced `LedgerEntry(refund)` rows while atomically decrementing `Order.refundableRemainingMinor` via OCC `version` checks.
   - **Late QRIS Post-Expiry:** Keep the timed-out leg at terminal `EXPIRED`; route the late webhook (within the `60s` grace listener) into `ExceptionEvent(type: lateQris)`. `Attach to Order` is enabled only if the target order has zero `PAID`/`SETTLED` legs (creating a new reconciled `PAID` leg); otherwise only `Issue Auto-Refund` is allowed.

2. **Canonical Monotonic Timers & Recovery Behaviors:**
   - **Dynamic QRIS TTL:** `5 minutes` (`300,000 ms` monotonic) + `60-second` post-expiry late-webhook grace listener.
   - **Boot Recovery (`01C`) Bypass:** `Supervisor Exception Bypass` remains hidden/locked during initial inquiry and unlocks only after a **`15-second`** monotonic network inquiry timeout, requiring Supervisor PIN + `BOOT_RECOVERY_DEFERRED` reason code.
   - **Split-Tender Leg 2 Decline (`03D`):** Executes **immediate automatic compensating reversal** (`RELEASE_HOLD`) of Leg 1 without holding customer funds in a manual retry grace window.

3. **Unified 6-Digit PIN, Lockout Ladder & Velocity Guards:**
   - Mandatory **6-digit PIN** with an optional keypad randomization toggle on `01A`.
   - Unified monotonic lockout ladder for all PIN entries:
     - Failures `1–3`: warning with remaining attempt count.
     - Failure `4`: `30-second` monotonic cooldown.
     - Failure `5–7`: `5-minute` monotonic lockout (`01D`).
     - Failure `8`: **Hard Lockdown** — unlocked exclusively via a signed one-time **Supervisor Override QR**.
   - Card velocity: block `> 3` charge attempts on the same `cardTokenHash` within `60 seconds`; require secondary Supervisor re-authentication on `> 2` refunds to the same `cardTokenHash` within `60 minutes`.

4. **Shift Custody, Held Orders & RBAC Elevation:**
   - **Single active shift per terminal.** `Lock Terminal / Switch Cashier` (`02I`) locks the register without closing the shift, allowing unlock by the same shift owner or takeover by a Supervisor PIN.
   - **Held Orders (`02F`)** persist across lock/handover and must be resumed or explicitly discarded before Shift Close (`05D`).
   - **RBAC:** Any authenticated cashier may open Supervisor Console (`05A–05D`) for read-only inspection; **every mutating action** (Void, Refund, Exception resolution, Boot Recovery bypass, EOD close/variance override) requires **Supervisor PIN + Structured Reason Code**.
   - **Chaos Console Entry (Staging Only):** Accessible via both the Operator Popover (`02I`) and a 5-tap secret gesture on the register top bar.

5. **Chaos Console (`06A`) Scope & Testable Hard Crash:**
   - Screen `06A` exposes **15 runtime-injectable fault toggles** (`Spec 06`'s 14 toggles — adding *Concurrent Wallet Spend Race* and *Mid-Flight KYC Freeze* missing from Stitch — plus *Forced App Update Mid-Payment*). The remaining 4 pure-logic/policy failure modes from `Spec 00` (duplicate tap debounce, single-column drift, rounding drift, offline cap/void-cutoff) are exercised directly via Register/EOD flows and automated unit/Tier 3 harnesses.
   - Hard-crash simulation (`Kill App Before EDC Ack`) routes through **`ProcessLifecyclePort`**: invokes real process termination (`exit(0)`) in interactive staging builds and a deterministic simulated cold-restart back into Boot Recovery (`01A`/`01C`) inside widget and integration tests.

## Consequences

- **Positive:** Resolves the `Spec 07` Void deadlock (`PAID -> REVERSED` when batch open) while keeping `SETTLED` strictly immutable and OCC-safe for partial refunds.
- **Positive:** Enables automated Tier 3 integration testing of `FM-11` (`Kill App Before EDC Ack`) without terminating the `flutter test` runner process.
- **Tradeoff:** Adding 3 toggles to `06A` beyond Stitch's 12 requires grouping cleanly under the existing light-mode card layout without vertical overflow on `1180x820` and `390x844`.
