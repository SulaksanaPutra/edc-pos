# POS — Domain Model, Lifecycles & Invariants

This document defines the canonical domain entities, state machines, accounting laws, security boundaries, and testable invariants for POS. All persistence schemas (`lib/adapters/database/`), pure-Dart domain logic (`lib/domain/`), Hexagonal ports (`lib/ports/`), and feature BLoCs (`lib/features/`) MUST conform to this model.

---

## 1. Core Domain Entities & Relationships

```mermaid
erDiagram
    TerminalConfig ||--o{ ShiftSession : "hosts (max 1 OPEN)"
    Operator ||--o{ ShiftSession : "opens / operates"
    CatalogItem ||--o{ OrderLineItem : "referenced by"
    ShiftSession ||--o{ Order : "contains"
    Order ||--|{ OrderLineItem : "composed of"
    Order ||--o{ PaymentLeg : "settled by"
    Order ||--o{ RefundRecord : "partially/fully refunded by"
    PaymentLeg ||--o{ LedgerEntry : "posts balanced DR/CR"
    PaymentLeg ||--o| OfflineQueueItem : "queued for replay"
    PaymentLeg ||--o{ RefundRecord : "reversed against"
    Order ||--o{ ExceptionEvent : "flagged by"
    ShiftSession ||--o| EodReconciliation : "closed by"
```

### 1.1 Configuration & Custody Entities

- **`TerminalConfig`** (locally seeded singleton in Drift):
  - `terminalId` (e.g., `AGT-9942`), `storeName` (e.g., `Kala Roastery`), `branchCode` (e.g., `#104`), `registerLabel` (e.g., `Reg 01`), `defaultFloatMinor` (int64, `>= 0`), `moneySettings` (`StoreMoneySettings` from the backend: currency, tax, cash rounding step, cash suggestions, offline limits), `bookingHours` (`BookingHours?` from the backend: opening and closing minute of the day, and minutes between booking times; resellers cannot sign in without it), `inventoryTrackingEnabled` (`false` by default).
- **`Operator`** (locally seeded staff roster):
  - `id` (UUIDv7), `displayName` (e.g., `Sarah Kusuma`, `Rina Santoso`, `Dimas R.`), `shortName`, `role` (`staff | supervisor | guest`), `pinHash` (salted hash of mandatory 6-digit PIN), `isActive`.
- **`CatalogItem`** (locally seeded Kala Roastery menu):
  - `id` (UUIDv7), `sku`, `name`, `category` (`BEV | PST | MRC | CUSTOM`), `unitPriceMinor` (int64, `> 0`), `stockCount` (nullable; ignored when `inventoryTrackingEnabled == false`), `isActive`.
- **`ShiftSession`**:
  - `id` (UUIDv7), `terminalId`, `batchNumber` (monotonic per terminal, e.g., `#402`), `batchStatus` (`OPEN | SETTLED`), `ownerOperatorId`, `activeOperatorId`, `openingFloatMinor` (int64, `>= 0`), `status` (`OPEN | LOCKED | CLOSED`), `openedAtServerMs`, `openedAtMonotonicMs`, `closedAtServerMs` (nullable).

### 1.2 Transaction & Financial Entities

- **`Order`**:
  - `id` (UUIDv7), `receiptNumber` (human-readable monotonic display ID, e.g., `#ORD-4092`), `shiftId` (FK -> `ShiftSession`), `operatorId` (FK -> `Operator`), `note` (nullable, used for Held Orders).
  - Monetary fields (all `int64` minor units of the store currency):
    - `subtotalMinor` (`>= 0`)
    - `discountMode` (`none | member10`)
    - `discountMinor` (`>= 0`)
    - `netTaxableMinor` (`subtotalMinor - discountMinor`)
    - `tax` (`TaxRule` snapshot) and `taxMinor` (`tax.basisPoints` on `netTaxableMinor` via Banker's Rounding)
    - `cashRoundingMinor` (signed int64, at most half a `cashRoundingStep`, `0` unless tender includes Cash)
    - `mdrMinor` (internal merchant expense estimate; **never** added to customer total)
    - `totalMinor` (`netTaxableMinor + taxMinor + cashRoundingMinor`)
    - `refundableRemainingMinor` (starts as `totalMinor + depositPaidMinor`, decremented atomically via OCC)
  - `status` (`OrderStatus`), `version` (int, starts at `1`, incremented on every OCC mutation), `createdAtServerMs`, `updatedAtServerMs`.
- **`OrderLineItem`**:
  - `id` (UUIDv7), `orderId` (FK -> `Order`), `catalogItemId` (nullable for ad-hoc Custom Amount Keypad items), `sku`, `name`, `unitPriceMinor` (`> 0`), `quantity` (`> 0`), `lineTotalMinor` (`unitPriceMinor * quantity`), `customNote` (nullable).
- **`PaymentLeg`**:
  - `id` (UUIDv7), `orderId` (FK -> `Order`, `ON DELETE RESTRICT`), `legIndex` (`0..N-1`), `idempotencyKey` (`UUIDv7`, `UNIQUE`), `tenderType` (`edcCard | qris | ewallet | loyaltyWallet | cash`), `amountMinor` (`> 0`).
  - Cash-specific metadata (nullable for non-cash): `cashTenderedMinor`, `cashChangeMinor`.
  - FSM tracking: `fsmState` (`PaymentLegState`), `fsmRank` (int `0..100`), `serverEventSeq` (int, starts at `0`).
  - External settlement refs: `edcReference` (nullable STAN/RRN), `approvalCode` (nullable 6-char), `maskedPan` (nullable, e.g., `481111******1114`), `cardTokenHash` (nullable, for velocity checks), `gatewayIntentId` (nullable), `batchId` (nullable).
  - Receipt tracking: `printCount` (int, default `0`).
  - Dual-clock fields: `expiresAtMonotonicMs` (nullable), `createdAtServerMs`, `updatedAtServerMs`.
- **`LedgerEntry`** (append-only, immutable):
  - `id` (UUIDv7), `journalBatchId` (UUIDv7 grouping all balanced lines of one atomic event), `orderId` (FK -> `Order`, `ON DELETE RESTRICT`), `paymentLegId` (FK -> `PaymentLeg`, `ON DELETE RESTRICT`), `accountCode` (canonical CoA enum), `debitMinor` (`>= 0`), `creditMinor` (`>= 0`), `entryType` (`capture | taxAccrual | mdrExpense | cashRounding | hold | releaseHold | voidTransaction | refund`), `entryHash` (SHA-256 chain digest), `createdAtServerMs`.
- **`RefundRecord`** (append-only, immutable):
  - `id` (UUIDv7), `orderId` (FK -> `Order`), `paymentLegId` (nullable FK -> `PaymentLeg`, empty when booking credit is returned), `idempotencyKey` (`UNIQUE`), `amountMinor` (`> 0`), `reasonCode` (`StructuredReasonCode`), `authorizedBySupervisorId` (FK -> `Operator`), `gatewayRefundRef` (nullable), `createdAtServerMs`. A Void writes one row per payment, plus one for credit (`ADR-0008`).
- **`OfflineQueueItem`**:
  - `id` (UUIDv7), `paymentLegId` (FK -> `PaymentLeg`), `payloadJson` (sanitized/tokenized JSON; zero raw PAN/CVV/PIN), `maskedCardHash` (nullable, for 2/hr offline velocity enforcement), `queuedAtMonotonicMs`, `ttlMs` (`14400000` = 4h), `retryCount`, `replayStatus` (`queued | syncing | settled | declinedOnReplay | expired`), `lastError` (nullable).
- **`ExceptionEvent`**:
  - `id` (UUIDv7), `type` (`lateQris | pendingAutoReversal | declinedOfflineReplay | stuckCompensation | eodMismatch`), `orderId` (nullable FK -> `Order`), `paymentLegId` (nullable FK -> `PaymentLeg`), `gatewayRef`, `amountMinor`, `latencyDeltaMs` (nullable), `status` (`open | attached | refunded | resolved`), `reasonCode` (nullable), `resolvedBySupervisorId` (nullable), `createdAtServerMs`, `resolvedAtServerMs` (nullable).
- **`EodReconciliation`**:
  - `id` (UUIDv7), `shiftId` (FK -> `ShiftSession`), `batchNumber`, per-rail snapshots (`walTotalMinor`, `edcTotalMinor`, `acquirerTotalMinor`, `varianceMinor` for Card, QRIS/Wallet, Cash), `expectedCashMinor`, `countedCashMinor`, `cashVarianceMinor`, `overrideReasonCode` (nullable), `approvedBySupervisorId` (nullable), `auditPackHash` (SHA-256), `closedAtServerMs`.

---

## 2. State Lifecycles & Transition Rules

### 2.1 PaymentLeg Monotonic FSM (`PaymentLegState`)

```mermaid
stateDiagram-v2
    [*] --> INITIATED : WAL commit before I/O (rank 0)
    INITIATED --> IN_FLIGHT : Dispatch to HAL/Gateway (rank 10)
    INITIATED --> EXPIRED : Local TTL elapsed (rank 100)
    IN_FLIGHT --> HELD : Volatile leg reserved (rank 20)
    IN_FLIGHT --> UNKNOWN_TIMEOUT : Network/HAL timeout (rank 20)
    IN_FLIGHT --> PAID : Approved / Captured (rank 50)
    IN_FLIGHT --> FAILED : Declined / Aborted (rank 100)
    IN_FLIGHT --> EXPIRED : QRIS/Wallet TTL elapsed (rank 100)
    HELD --> PAID : Final leg succeeded; commit hold (rank 50)
    HELD --> COMPENSATING : Later leg failed; start rollback (rank 40)
    HELD --> REVERSED : Direct hold release confirmed (rank 100)
    UNKNOWN_TIMEOUT --> PAID : Inquiry confirmed capture (rank 50)
    UNKNOWN_TIMEOUT --> COMPENSATING : Force reversal initiated (rank 40)
    UNKNOWN_TIMEOUT --> REVERSED : Auto-reversal confirmed (rank 100)
    UNKNOWN_TIMEOUT --> FAILED : Confirmed uncaptured/declined (rank 100)
    UNKNOWN_TIMEOUT --> EXPIRED : Intent expired uncaptured (rank 100)
    COMPENSATING --> REVERSED : Rollback acknowledged (rank 100)
    COMPENSATING --> FAILED : Rollback failed -> ExceptionEvent (rank 100)
    PAID --> SETTLED : EOD batch settled (rank 100)
    PAID --> REVERSED : Pre-settlement Void ONLY when batch OPEN (rank 100)
    SETTLED --> [*]
    REVERSED --> [*]
    FAILED --> [*]
    EXPIRED --> [*]
```

| State | Monotonic Rank | Terminal? | Permitted Next States | Guard Conditions |
|---|---:|---|---|---|
| `INITIATED` | `0` | No | `IN_FLIGHT`, `EXPIRED` | Persisted to SQLCipher WAL before any I/O |
| `IN_FLIGHT` | `10` | No | `HELD`, `UNKNOWN_TIMEOUT`, `PAID`, `FAILED`, `EXPIRED` | Cancel/Back locked during `READING_CHIP` & `AUTHORIZING` |
| `HELD` | `20` | No | `PAID`, `COMPENSATING`, `REVERSED` | Volatile tender hold (Loyalty/Wallet); `180s` server lease TTL |
| `UNKNOWN_TIMEOUT` | `20` | No | `PAID`, `COMPENSATING`, `REVERSED`, `FAILED`, `EXPIRED` | Blocks re-charge; exponential backoff inquiry (`2s, 4s, 8s, 16s`) |
| `COMPENSATING` | `40` | No | `REVERSED`, `FAILED` | Immediate automatic rollback on Split-Tender Leg 2 decline |
| `PAID` | `50` | No | `SETTLED`, `REVERSED` | `PAID -> REVERSED` permitted **only** when `batchStatus == OPEN` (Void + Supervisor PIN + Reason Code) |
| `SETTLED` | `100` | **Yes** | None | Immutable capture leg; post-settlement partial/full refunds create `RefundRecord` + `LedgerEntry(refund)` |
| `REVERSED` | `100` | **Yes** | None | Terminal rollback or open-batch Void |
| `FAILED` | `100` | **Yes** | None | Terminal decline, abort, or failed compensation (logs `ExceptionEvent`) |
| `EXPIRED` | `100` | **Yes** | None | Terminal expiry; late QRIS webhook within 60s grace does **not** mutate expired leg — creates `ExceptionEvent(lateQris)` |

**Monotonic Transition Guard Invariants:**
1. Terminal states (`rank >= 100`) never accept any outgoing transition.
2. Incoming event must satisfy `incomingSeq > currentSeq`.
3. `next.rank >= current.rank` (strictly non-regressive) and `(current, next)` must exist in the permitted matrix.
4. `PAID -> REVERSED` is rejected unless `shift.batchStatus == OPEN`.
5. Late QRIS settlement arriving after `EXPIRED` never reverts or mutates the expired leg; it inserts `ExceptionEvent(type: lateQris, status: open)`. Resolving via `Attach to Order` is permitted **only** if target `Order.status` is `locked` or `cancelled` with zero `PAID`/`SETTLED` legs (creating a new reconciled `PAID` leg); if target order is already `paid`, `Attach to Order` is hard-disabled and only `Issue Auto-Refund` is allowed.

### 2.2 Order Lifecycle (`OrderStatus`)

- `draft`: Active cart in Register (`02A`) or parked as a Held Order (`02F`, `note != null`). Mutable.
- `locked`: Snapshot committed to WAL with minted `orderId` and `PaymentLeg(INITIATED)` rows. Cart items and amounts are **immutable**.
- `paid`: All required `PaymentLeg` rows reached `PAID` (or `SETTLED`) and `SUM(paidLegs.amountMinor) == order.totalMinor`.
- `partiallyRefunded`: One or more `RefundRecord` entries applied against a `SETTLED` order with `0 < refundableRemainingMinor < totalMinor + depositPaidMinor`.
- `voided`: All legs reversed via pre-settlement Void (`batchStatus == OPEN`) OR full post-settlement refund completed (`refundableRemainingMinor == 0`).
- `cancelled`: Order aborted before capture or rolled back completely via split-tender compensation saga; zero net financial capture.

### 2.3 Shift Custody & Held Orders Lifecycle

- A terminal enforces **at most one active shift** (`status IN (OPEN, LOCKED)`).
- `OPEN -> LOCKED`: Triggered by `Lock Terminal / Switch Cashier` (`02I`). Locks register UI without closing the shift. Unlocking requires either the **same shift owner's 6-digit PIN** or a **Supervisor PIN takeover** (updating `activeOperatorId` while preserving shift audit lineage).
- **Held Orders (`02F`)**: Persisted in Drift (`status = draft`, `isHeld = true`). Survive terminal lock and supervisor handover. Before `OPEN -> CLOSED` on Screen `05D`, all Held Orders must be explicitly resumed or discarded (nonzero held orders block shift close with a prompt linking to Held Orders).
- `OPEN -> CLOSED`: Executed only via 3-Way EOD Reconciliation (`05D`) once all open `ExceptionEvent` rows are resolved and all Held Orders are cleared. Triggers `PRAGMA wal_checkpoint(TRUNCATE)`.

---

## 3. Domain Invariants (Testable Laws)

### 3.1 Currency, Pricing & Rounding Laws
1. **Strict Integer Representation:** Every monetary attribute is `int` (`int64` minor units) or `Money`, which carries its `Currency` and rejects mixing currencies. Zero `double` or `num` types in `lib/domain/**`; zero hardcoded currencies, tax rates, or limits in `lib/**` (`FIN-12`). Sales are blocked until `StoreMoneySettings` are loaded, and the currency cannot change while orders exist.
2. **Pricing Pipeline Formula:**
   - `subtotalMinor = SUM(item.unitPriceMinor * item.quantity)`
   - `discountMinor = (discountMode == member10) ? applyBasisPoints(subtotalMinor, 1000) : 0`
   - `netTaxableMinor = subtotalMinor - discountMinor`
   - `taxMinor = applyBasisPoints(netTaxableMinor, tax.basisPoints)` (Banker's Rounding half-to-even)
   - `preRoundingTotalMinor = netTaxableMinor + taxMinor`
   - `cashRoundingMinor`: if payment includes a Cash tender leg, `roundToStepHalfEven(preRoundingTotalMinor, cashRoundingStep) - preRoundingTotalMinor`; otherwise `0`.
   - `totalMinor = preRoundingTotalMinor + cashRoundingMinor`
   - `mdrMinor`: internal merchant fee estimate (e.g., `150 bps` EDC Card, `70 bps` QRIS, `0 bps` Cash) computed via Banker's Rounding; **never** added to `totalMinor`.
3. **Split-Tender Conservation:** `SUM(leg.amountMinor for leg in order.legs) == order.totalMinor`. Even splits use Hare-Niemeyer largest remainder so zero minor units are created or lost.

### 3.2 Double-Entry Accounting Conservation Laws
4. **Zero-Sum Journal Batch:** For every `journalBatchId`, every `orderId`, and the entire `LedgerEntries` table:
   - `SUM(debitMinor) == SUM(creditMinor)` (net delta `== 0`)
   - Every row has `(debitMinor > 0 && creditMinor == 0) || (creditMinor > 0 && debitMinor == 0)` (no zero-value or dual-sided rows).
5. **Canonical Postings per Event Type:**

| Event | Debit Account (`DR`) | Credit Account (`CR`) | Amount |
|---|---|---|---|
| **Capture (Cash)** | `1010-CASH` | `4010-GROSS_SALES` | `leg.amountMinor` |
| **Capture (Card/QRIS/Wallet)** | `1020-MERCHANT_CLEARING` | `4010-GROSS_SALES` | `leg.amountMinor` |
| **Tax Accrual** | `4010-GROSS_SALES` | `2010-TAX_PAYABLE` | `taxMinor` (pro-rata via Hare-Niemeyer across legs) |
| **MDR Expense (Internal)** | `5010-MDR_EXPENSE` | `1020-MERCHANT_CLEARING` | `leg.mdrMinor` (when `> 0`) |
| **Part Payment for a Later Visit** | `1010-CASH` or `1020-MERCHANT_CLEARING` | `2030-CUSTOMER_DEPOSITS` | `leg.amountMinor`, with no tax until the visit |
| **Deposit or Credit Used** | `2030-CUSTOMER_DEPOSITS` | `4010-GROSS_SALES` | `order.depositPaidMinor` |
| **Cash Rounding (`+delta`)** | `4010-GROSS_SALES` | `5020-ROUNDING_ADJ` | `abs(cashRoundingMinor)` when `> 0` |
| **Cash Rounding (`-delta`)** | `5020-ROUNDING_ADJ` | `4010-GROSS_SALES` | `abs(cashRoundingMinor)` when `< 0` |
| **Hold (Split Leg 1 Reserve)** | `1030-WALLET_ESCROW` | `2020-UNSETTLED_HOLD` | `leg.amountMinor` |
| **Hold Commit (On Final Leg Paid)** | `2020-UNSETTLED_HOLD` | `4010-GROSS_SALES` | `leg.amountMinor` |
| **Release Hold (Compensation)** | `2020-UNSETTLED_HOLD` | `1030-WALLET_ESCROW` | `leg.amountMinor` |
| **Pre-Settlement Void** | Exact mirror (swap DR/CR) of every ledger row of the order, credit included | — | Full order |
| **Post-Settlement Refund** | `4010-GROSS_SALES` (+ pro-rata `2010-TAX_PAYABLE`) | The account that received the payment (`1010`, `1020`, or `1030`) | `refundAmountMinor` |
| **Booking Credit Returned** | `4010-GROSS_SALES` (+ pro-rata `2010-TAX_PAYABLE`) | `2030-CUSTOMER_DEPOSITS` | `refundAmountMinor`, only after all payments are returned |

### 3.3 Persistence, Durability & Dual-Clock Laws
6. **SQLCipher Hardening:** Every DB connection applies `PRAGMA key`, `PRAGMA cipher_compatibility = 4`, `PRAGMA journal_mode = WAL`, `PRAGMA synchronous = FULL`, `PRAGMA foreign_keys = ON`, `PRAGMA busy_timeout = 5000` prior to migrations.
7. **WAL-Before-I/O:** `Order(locked)` and `PaymentLeg(initiated)` with `UUIDv7` `idempotencyKey` (`UNIQUE`) MUST commit inside a single SQLite transaction *before* calling `EdcDriverPort` or `PaymentGatewayPort`.
8. **Dual-Clock Separation:** Zero `DateTime.now()` calls in `lib/domain/fsm/**` or any TTL/timeout/lockout evaluator. All expiries (`5m` QRIS TTL, `60s` late-webhook grace, `15s` Boot Recovery bypass unlock, `30s`/`5m` PIN cooldowns, `4h` offline queue TTL) use `DualClock.monotonicMs`. Wall-clock drift `> 2.0s` against server time blocks shift open until resynced.
9. **Printer Decoupling:** `ReceiptPrinterPort` faults never transition a `PAID` leg back or block `Start New Sale`. `printCount` increments in WAL prior to transmitting ESC/POS bytes; any print with `printCount >= 1` injects `*** DUPLICATE COPY / REPRINT ***`.

### 3.4 Offline Queue Risk Laws
10. **Eligible Rails Offline:** Only `cash` and offline-queued `edcCard` are permitted while offline. `qris`, `ewallet`, and `loyaltyWallet` are hard-disabled when offline.
11. **Hard Offline Risk Caps:** Before enqueuing an offline authorization, all five bounds must hold:
    - `queuedCount < 10`
    - `singleTicketAmountMinor <= offlineMaxSingleTicketMinor`
    - `cumulativeExposureMinor + amountMinor <= offlineMaxCumulativeExposureMinor`
    - `ttlMs == 14400000` (`4 hours` monotonic)
    - Same `maskedCardHash` has `< 2` offline authorizations in the rolling `60-minute` monotonic window.
12. **FIFO Replay & Quarantine:** On reconnect, items replay strictly FIFO using their original `idempotencyKey`. Any item rejected by the host transitions to `declinedOnReplay` and inserts an `ExceptionEvent(type: declinedOfflineReplay, status: open)`.

### 3.5 Security, RBAC, Velocity & EOD Laws
13. **PIN Format & Unified Lockout Ladder (Monotonic):**
    - Mandatory `6-digit` numeric PIN (keypad randomization optional toggle).
    - Consecutive failures `1–3`: inline warning with remaining attempts.
    - Failure `4`: `30-second` monotonic cooldown (keypad disabled).
    - Failure `5–7`: `5-minute` monotonic lockout (`01D`).
    - Failure `8`: `Hard Lockdown` — terminal stays locked until unlocked by scanning a signed one-time **Supervisor Override QR**.
14. **Card Velocity Guards:**
    - Charge velocity: `> 3` attempts with the same `cardTokenHash` in a rolling `60-second` monotonic window are blocked locally.
    - Refund velocity: `> 2` refunds to the same `cardTokenHash` in a rolling `60-minute` monotonic window raise `ERR_VELOCITY_SUSPICION` and require secondary Supervisor re-authentication.
15. **RBAC & Elevation Matrix:**
    - Any authenticated operator (`staff`, `supervisor`) may open Supervisor Console (`05A–05D`) in read-only inspection mode.
    - Every **mutating** privileged action — pre-settlement Void, post-settlement Refund, Exception resolution (`Attach to Order` / `Issue Auto-Refund` / `Force Void`), Boot Recovery `Supervisor Exception Bypass` (after `15s` timeout), and EOD `Settle Batch & Close Shift` / variance override — requires **Supervisor PIN** (`role == supervisor`) + **Structured Reason Code**.
16. **Void vs. Refund Mutual Exclusion & OCC:**
    - `batchStatus == OPEN` exposes **Void Transaction** only; `batchStatus == SETTLED` exposes **Issue Refund** only. Never both simultaneously.
    - Partial/full refunds execute `UPDATE orders SET refundable_remaining_minor = refundable_remaining_minor - :amount, version = version + 1 WHERE id = :id AND refundable_remaining_minor >= :amount AND version = :expectedVersion`. Zero rows affected aborts with `ERR_CONCURRENT_REFUND_ATTEMPT`.
17. **EOD 3-Way Reconciliation & Shift Closure Gate:**
    - Per-rail matrix: **Card** compares `Local WAL` vs. `EDC Batch` vs. `Acquirer Settlement`; **QRIS/E-Wallet** compares `Local WAL` vs. `Acquirer Settlement` (`EDC = N/A`); **Cash** compares `Local WAL` vs. `Physical Counted Cash` (`EDC/Acquirer = N/A`).
    - Open `ExceptionEvent` rows (`openCount > 0`) and unresolved Held Orders **hard-block** shift closure (no override).
    - Non-zero rail or cash drawer variance blocks closure unless signed off with **Supervisor PIN + `EOD_VARIANCE_APPROVED` Reason Code**.
18. **Production Chaos Isolation:** `lib/main_production.dart` has zero transitive imports from `lib/features/chaos_console/` or any `Simulated*`/`Mock*` adapter. `ProcessLifecyclePort` triggers real termination only in interactive staging and simulated cold-restart in test harnesses.
