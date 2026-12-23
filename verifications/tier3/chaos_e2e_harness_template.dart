/// UI-06 (Tier 3): Spec 00 — 19 Failure Modes E2E Chaos Graduation Matrix.
/// Wire this list into your staging integration_test/ suite using SimulatedHalEdcAdapter & SandboxPaymentGatewayAdapter.
const List<String> aegisTill19FailureModes = [
  'FM-01: Power loss / battery pull mid-EDC chip read (WAL recovery on boot 01C)',
  'FM-02: Network drop during QRIS authorization (UNKNOWN_TIMEOUT -> inquiry reconciliation 03C)',
  'FM-03: Late out-of-order PENDING webhook arriving after PAID (monotonic FSM rejection)',
  'FM-04: Cashier double-tap on Charge CTA within 750ms (UUIDv7 single-flight coalescing)',
  'FM-05: Split-tender Leg 2 declined after Leg 1 paid (Saga auto-compensation 03D)',
  'FM-06: Thermal printer PAPER_OUT on receipt print (non-blocking 04B Start New Sale enabled)',
  'FM-07: Thermal printer LID_OPEN mid-receipt (retry / switch printer without losing sale)',
  'FM-08: Bluetooth printer disconnect timeout (auto-fallback to digital QR receipt)',
  'FM-09: EDC USB/AIDL cable disconnect mid-session (graceful peripheral degraded pill)',
  'FM-10: Offline store-and-forward count cap reached (10 txns hard block)',
  'FM-11: Offline store-and-forward exposure cap exceeded (> Rp 2.000.000 hard block)',
  'FM-12: Offline queue item TTL exceeded (> 4h monotonic clock expiry)',
  'FM-13: Device wall clock tampered backward (DualClock monotonicMs unaffected)',
  'FM-14: QRIS 5-minute countdown expiry while customer scans late (deterministic expiry)',
  'FM-15: 3 consecutive invalid cashier PIN attempts (5-minute lockout 01D + Supervisor QR override)',
  'FM-16: Refund attempted on OPEN batch (forced zero-fee Void Transaction)',
  'FM-17: Over-refund attempt on SETTLED batch (capped strictly at refundable_remaining_minor)',
  'FM-18: SQLite busy lock contention during concurrent sync & sale (busy_timeout=5000 + WAL)',
  'FM-19: EOD 3-way reconciliation mismatch between Local WAL, EDC Batch, and Cloud Gateway (05D alert)',
];
