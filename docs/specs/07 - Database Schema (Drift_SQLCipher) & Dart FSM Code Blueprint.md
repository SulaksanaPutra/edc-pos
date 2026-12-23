Architectural Specification and Production Implementation for the AegisTill POS Embedded Engine.

# 1. Overview & Persistence Strategy

In an enterprise mPOS terminal, local persistence is not a simple offline cache; it serves as the critical terminal-level Write-Ahead Log (WAL), offline execution store, double-entry financial ledger, and End-of-Day (EOD) reconciliation source of truth. Even when operating against Sandbox or dummy gateway backends, physical hardware events (e.g., thermal printer head disconnect, battery drop, POS kernel kill, Bluetooth EDC disconnect) require zero-data-loss durability.

 \[UI / Checkout Flow\]

│

▼

┌───────────────────────┐

│ CheckoutSagaCoord │

└───────────┬───────────┘

│ (Atomic Write Ahead Log)

▼

┌───────────────────────────────┐

│ Drift + SQLCipher (Encrypted) │

│ - Orders │

│ - PaymentLegs (FSM WAL) │

│ - LedgerEntries (Double-Entry│

└───────────────┬───────────────┘

│

┌────────┴────────┐

▼ ▼

┌──────────────┐ ┌──────────────┐

│ External EDC │ │ Cloud Gateway│

│ (Serial/BLE) │ │ (HTTPS) │

└──────────────┘ └──────────────┘

## 1.1 SQLite + SQLCipher Configuration

The database engine runs on sqlite3 using the native SQLCipher amalgamation to guarantee AES-256 encryption-at-rest. The encryption key is derived and retrieved from platform-specific secure hardware:

- **Android:** Android Keystore provider using AES-GCM-256 wrapped master keys.

- **iOS:** Secure Enclave / Keychain Services (kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly).

Database initialization must inject low-level PRAGMAs immediately upon opening the connection handle prior to executing migrations or schema checks:

PRAGMA key = "x'HEX_ENCODED_PASSPHRASE_FROM_KEYSTORE'";

PRAGMA cipher_compatibility = 4;

PRAGMA journal_mode = WAL;

PRAGMA synchronous = FULL;

PRAGMA foreign_keys = ON;

PRAGMA busy_timeout = 5000;



- journal_mode = WAL: Eliminates concurrency deadlocks between background event sync/polling and UI read transactions.

- synchronous = FULL: Guarantees that every committed transaction is physically flushed to non-volatile flash before the database driver returns, avoiding data truncation on unexpected power loss.

- foreign_keys = ON: Enforces relational constraints across payment legs and split-tender dependencies.

## 1.2 Time & Monetary Invariants

1.  **Strict Minor-Unit Currency (int64):** Floats and doubles are prohibited across all persistence, state machines, and transport layers. Monetary amounts are represented strictly as signed 64-bit integers (BigInt in Dart, INTEGER in SQLite) representing the minor unit (e.g., IDR 10,000 is represented as 10000, USD \$10.50 as 1050).

2.  **Dual-Clock System:** Device system clocks are inherently unreliable due to network time synchronization jumps, battery drain resets, and manual manipulation. Every persisted transactional entity captures:

    - server_synced_ms (int64): UTC Unix epoch millisecond timestamp, periodically corrected against the cloud gateway response header clock offset.

    - monotonic_ms (int64): Nanosecond or millisecond tick counter sourced from dart:developer or native CLOCK_MONOTONIC_RAW (Android) / mach_continuous_time (iOS), immune to time adjustments. Used strictly for timeouts, TTL expiration, and state expiration guards.

# 2. Complete Drift (SQLite) Database Schema

The following production Dart code provides the complete table definitions for the AegisTill database engine. Save this file as lib/data/local/database_schema.dart.

import 'package:drift/drift.dart';

// --- ENUMS & CONVERTERS ---

enum OrderStatus {

draft,

locked,

paid,

partiallyRefunded,

voided,

cancelled,

}

enum TenderType {

edcCard,

qris,

ewallet,

loyaltyWallet,

cash,

}

enum PaymentLegState {

initiated,

inFlight,

unknownTimeout,

held,

paid,

settled,

compensating,

reversed,

failed,

expired,

}

enum LedgerEntryType {

capture,

hold,

releaseHold,

voidTransaction,

refund,

}

enum OfflineReplayStatus {

queued,

syncing,

settled,

declinedOnReplay,

expired,

}

enum ExceptionEventType {

lateQris,

pendingAutoReversal,

declinedOfflineReplay,

stuckCompensation,

eodMismatch,

}

enum ExceptionEventStatus {

open,

attached,

refunded,

resolved,

}

// --- TABLE DEFINITIONS ---

@DataClassName('OrderRecord')

class Orders extends Table {

// UUIDv7 string (36 chars)

TextColumn get id =\> text().withLength(min: 36, max: 36)();

TextColumn get shiftId =\> text().withLength(min: 36, max: 36)();

// Minor units (int64)

Int64Column get totalMinor =\> int64()();

Int64Column get taxMinor =\> int64()();

Int64Column get mdrMinor =\> int64()();

Int64Column get refundableRemainingMinor =\> int64()();

// Lifecycle & Optimistic Locking

TextColumn get status =\> textEnum\<OrderStatus\>()();

IntColumn get version =\> integer().withDefault(const Constant(1))();

// Dual-clock timestamps

Int64Column get createdAtMs =\> int64()();

Int64Column get updatedAtMs =\> int64()();

@override

Set\<Column\> get primaryKey =\> {id};

}

@DataClassName('PaymentLegRecord')

class PaymentLegs extends Table {

TextColumn get id =\> text().withLength(min: 36, max: 36)();

TextColumn get orderId =\> text().references(Orders, \#id, onDelete: KeyAction.restrict)();

IntColumn get legIndex =\> integer()();

TextColumn get idempotencyKey =\> text().customConstraint('UNIQUE')();

TextColumn get tenderType =\> textEnum\<TenderType\>()();

Int64Column get amountMinor =\> int64()();

// FSM Enforcement

TextColumn get fsmState =\> textEnum\<PaymentLegState\>()();

IntColumn get fsmRank =\> integer()();

IntColumn get serverEventSeq =\> integer().withDefault(const Constant(0))();

// External Settlement References

TextColumn get edcReference =\> text().nullable()(); // STAN / RRN

TextColumn get gatewayIntentId =\> text().nullable()();

TextColumn get batchId =\> text().nullable()();

IntColumn get printCount =\> integer().withDefault(const Constant(0))();

// Monotonic expiration tracking

Int64Column get expiresAtMonotonicMs =\> int64().nullable()();

Int64Column get createdAtMs =\> int64()();

Int64Column get updatedAtMs =\> int64()();

@override

Set\<Column\> get primaryKey =\> {id};

}

@DataClassName('LedgerEntryRecord')

class LedgerEntries extends Table {

TextColumn get id =\> text().withLength(min: 36, max: 36)();

TextColumn get orderId =\> text().references(Orders, \#id, onDelete: KeyAction.restrict)();

TextColumn get paymentLegId =\> text().references(PaymentLegs, \#id, onDelete: KeyAction.restrict)();

// Account identifier: e.g. CUSTOMER_WALLET, MERCHANT_CLEARING, TAX_PAYABLE

TextColumn get accountCode =\> text().withLength(min: 3, max: 64)();

Int64Column get debitMinor =\> int64()();

Int64Column get creditMinor =\> int64()();

TextColumn get entryType =\> textEnum\<LedgerEntryType\>()();

Int64Column get createdAtMs =\> int64()();

@override

Set\<Column\> get primaryKey =\> {id};

}

@DataClassName('OfflineQueueRecord')

class OfflineQueue extends Table {

TextColumn get id =\> text().withLength(min: 36, max: 36)();

TextColumn get paymentLegId =\> text().references(PaymentLegs, \#id, onDelete: KeyAction.cascade)();

// Encrypted / Tokenized JSON payload

TextColumn get payloadJson =\> text()();

Int64Column get queuedAtMonotonicMs =\> int64()();

Int64Column get ttlMs =\> int64()();

IntColumn get retryCount =\> integer().withDefault(const Constant(0))();

TextColumn get replayStatus =\> textEnum\<OfflineReplayStatus\>()();

TextColumn get lastError =\> text().nullable()();

@override

Set\<Column\> get primaryKey =\> {id};

}

@DataClassName('ExceptionEventRecord')

class ExceptionEvents extends Table {

TextColumn get id =\> text().withLength(min: 36, max: 36)();

TextColumn get type =\> textEnum\<ExceptionEventType\>()();

TextColumn get orderId =\> text().nullable().references(Orders, \#id, onDelete: KeyAction.setNull)();

TextColumn get gatewayRef =\> text()();

Int64Column get amountMinor =\> int64()();

TextColumn get status =\> textEnum\<ExceptionEventStatus\>()();

TextColumn get resolvedByCashierId =\> text().nullable()();

Int64Column get createdAtMs =\> int64()();

@override

Set\<Column\> get primaryKey =\> {id};

}

## 2.1 Double-Entry Balance Invariant

The LedgerEntries table forms a client-side immutable balance sheet. For any given transaction flow identified by an orderId or paymentLegId, the fundamental accounting equation is strictly enforced:

\$\$\sum \text{debitMinor} = \sum \text{creditMinor}\$\$

| Entry Type | Debit Account (DR) | Credit Account (CR) | Invariant Guard |
|----|----|----|----|
| **Capture (Card/Cash)** | MERCHANT_CLEARING | REVENUE_SALES | \$\Delta \text{DR} = \Delta \text{CR} = \text{Gross}\$ |
| **Tax Accrual** | REVENUE_SALES | TAX_PAYABLE | \$\Delta \text{DR} = \Delta \text{CR} = \text{Tax}\$ |
| **MDR Deduction** | MDR_EXPENSE | MERCHANT_CLEARING | \$\Delta \text{DR} = \Delta \text{CR} = \text{MDR Fee}\$ |
| **Hold (Pre-auth)** | CUSTOMER_WALLET_ESCROW | MERCHANT_UNSETTLED_HOLD | Exact Match on Leg Amount |
| **Release Hold** | MERCHANT_UNSETTLED_HOLD | CUSTOMER_WALLET_ESCROW | Exact Offset of Hold Leg |

Transactions that do not evaluate to zero net balance across the involved accounts are rejected at the service repository layer before invoking SQLite COMMIT.

# 3. Monotonic Finite State Machine (FSM) — Dart Implementation

To prevent edge cases such as out-of-order network responses, delayed polling results, or late QRIS webhooks corrupting finalized state, every payment leg transition must pass through a monotonic guard.

## 3.1 State Hierarchy and Rank Table

 ┌─────────────┐

│ INITIATED │ (Rank 0)

└──────┬──────┘

│

▼

┌─────────────┐

┌─────────┤ IN_FLIGHT ├─────────┐ (Rank 10)

│ └──────┬──────┘ │

│ │ │

▼ ▼ ▼

┌──────────────┐ ┌─────────────┐ ┌──────────────┐

│UNKNOWN_TIMEO.│ │ HELD │ │ FAILED │ (Rank 100, Terminal)

└──────┬───────┘ └──────┬──────┘ └──────────────┘

│ │

├────────────────┤

│ │

▼ ▼

┌──────────────┐ ┌─────────────┐

│ PAID │ │COMPENSATING │ (Rank 40)

└──────┬───────┘ └──────┬──────┘

│ │

▼ ▼

┌──────────────┐ ┌─────────────┐

│ SETTLED │ │ REVERSED │ (Rank 100, Terminal)

└──────────────┘ └─────────────┘

(Rank 100, Term)



| State | Monotonic Rank | Terminal? | Allowed Prior States |
|----|----|----|----|
| INITIATED | 0 | No | None (Entry Point) |
| IN_FLIGHT | 10 | No | INITIATED |
| UNKNOWN_TIMEOUT | 20 | No | IN_FLIGHT |
| HELD | 20 | No | IN_FLIGHT |
| COMPENSATING | 40 | No | HELD, UNKNOWN_TIMEOUT |
| PAID | 50 | No | IN_FLIGHT, UNKNOWN_TIMEOUT, HELD |
| SETTLED | 100 | **Yes** | PAID |
| REVERSED | 100 | **Yes** | COMPENSATING, HELD, UNKNOWN_TIMEOUT |
| FAILED | 100 | **Yes** | IN_FLIGHT, UNKNOWN_TIMEOUT |
| EXPIRED | 100 | **Yes** | INITIATED, IN_FLIGHT, UNKNOWN_TIMEOUT |

## 3.2 FSM Guard Engine

Save this file as lib/domain/fsm/payment_fsm_guard.dart.t\
import '../data/local/database_schema.dart';

extension PaymentLegStateExtension on PaymentLegState {\
int get rank {\
switch (this) {\
case PaymentLegState.initiated:\
return 0;\
case PaymentLegState.inFlight:\
return 10;\
case PaymentLegState.unknownTimeout:\
case PaymentLegState.held:\
return 20;\
case PaymentLegState.compensating:\
return 40;\
case PaymentLegState.paid:\
return 50;\
case PaymentLegState.settled:\
case PaymentLegState.reversed:\
case PaymentLegState.failed:\
case PaymentLegState.expired:\
return 100;\
}\
}

bool get isTerminal =\> rank \>= 100;\
}

class FsmTransitionException implements Exception {\
final String message;\
final PaymentLegState current;\
final PaymentLegState target;\
final int currentSeq;\
final int incomingSeq;

FsmTransitionException(\
this.message, {\
required this.current,\
required this.target,\
required this.currentSeq,\
required this.incomingSeq,\
});

@override\
String toString() =\>\
'FsmTransitionException: \$message (\$current\[seq:\$currentSeq\] -\> \$target\[seq:\$incomingSeq\])';\
}

class PaymentFsmGuard {\
const PaymentFsmGuard.\_();

/// Validates state transitions using monotonic rank, terminal state restrictions,\
/// and server event sequence order.\
static bool canTransition({\
required PaymentLegState current,\
required PaymentLegState next,\
required int currentSeq,\
required int incomingSeq,\
}) {\
// 1. Terminal state check: Once a state is terminal, no changes are allowed\
if (current.isTerminal) {\
return false;\
}

// 2. Reject out-of-order incoming events using sequence numbering

if (incomingSeq \<= currentSeq) {

return false;

}

// 3. Monotonic rank progression: Regressive state moves are rejected

if (next.rank \< current.rank) {

return false;

}

// 4. Concrete transition matrix validation

switch (current) {

case PaymentLegState.initiated:

return next == PaymentLegState.inFlight \|\| next == PaymentLegState.expired;

case PaymentLegState.inFlight:

return next == PaymentLegState.held \|\|

next == PaymentLegState.paid \|\|

next == PaymentLegState.unknownTimeout \|\|

next == PaymentLegState.failed \|\|

next == PaymentLegState.expired;

case PaymentLegState.unknownTimeout:

// Blocks new charges. Only transitions to verified resolution or rollbacks

return next == PaymentLegState.paid \|\|

next == PaymentLegState.compensating \|\|

next == PaymentLegState.reversed \|\|

next == PaymentLegState.failed \|\|

next == PaymentLegState.expired;

case PaymentLegState.held:

// Split-tender Leg 1: Commit (PAID) or Rollback (COMPENSATING)

return next == PaymentLegState.paid \|\|

next == PaymentLegState.compensating \|\|

next == PaymentLegState.reversed;

case PaymentLegState.compensating:

// Active rollback saga

return next == PaymentLegState.reversed \|\| next == PaymentLegState.failed;

case PaymentLegState.paid:

// End-of-day settlement batching

return next == PaymentLegState.settled;

case PaymentLegState.settled:

case PaymentLegState.reversed:

case PaymentLegState.failed:

case PaymentLegState.expired:

return false;

}



}

/// Asserts transition validity and throws an exception on violation.\
static void assertTransition({\
required PaymentLegState current,\
required PaymentLegState next,\
required int currentSeq,\
required int incomingSeq,\
}) {\
if (!canTransition(\
current: current,\
next: next,\
currentSeq: currentSeq,\
incomingSeq: incomingSeq,\
)) {\
throw FsmTransitionException(\
'Illegal state transition rejected by monotonic guard.',\
current: current,\
target: next,\
currentSeq: currentSeq,\
incomingSeq: incomingSeq,\
);\
}\
}\
}



\## 4. Split-Tender Saga Coordinator & Boot Recovery Service

\### 4.1 Split-Tender Saga Coordinator Pattern

The Saga Coordinator handles transactions spanning multiple payment types (e.g., partial payment via Customer Loyalty Wallet followed by card capture on an external EDC). It enforces two core execution rules:

1\. \*\*WAL-First Persistence:\*\* Write the \`Order\` and all \`PaymentLegs\` to SQLite before initiating network calls or serial commands to the terminal hardware.

2\. \*\*Compensating Sagas:\*\* If any subsequent leg fails or times out, all prior authorized or held legs are rolled back via compensating reversals.

\`\`\`dart

import 'dart:async';

import 'package:drift/drift.dart';

import '../data/local/database_schema.dart';

import 'payment_fsm_guard.dart';

abstract class AppDatabaseInterface {

Future\<T\> transaction\<T\>(Future\<T\> Function() action);

Future\<void\> insertOrder(OrdersCompanion order);

Future\<void\> insertPaymentLeg(PaymentLegsCompanion leg);

Future\<void\> updatePaymentLegState({

required String legId,

required PaymentLegState state,

required int seq,

String? edcRef,

});

Future\<PaymentLegRecord\> getLegById(String legId);

Future\<void\> recordLedgerEntry(LedgerEntriesCompanion entry);

}

abstract class ExternalPaymentDriver {

Future\<DriverResult\> executeHold({required String legId, required BigInt amountMinor});

Future\<DriverResult\> executeCapture({required String legId, required BigInt amountMinor});

Future\<DriverResult\> executeCompensatingReversal({required String legId, required String holdRef});

Future\<DriverResult\> queryStatus({required String idempotencyKey, String? edcRef});

}

class DriverResult {

final bool success;

final bool isTimeout;

final String? reference;

final String? errorMessage;

DriverResult({

required this.success,

this.isTimeout = false,

this.reference,

this.errorMessage,

});

}

class CheckoutSagaCoordinator {

final AppDatabaseInterface db;

final ExternalPaymentDriver walletDriver;

final ExternalPaymentDriver edcDriver;

CheckoutSagaCoordinator({

required this.db,

required this.walletDriver,

required this.edcDriver,

});

Future\<void\> executeSplitCheckout({

required String orderId,

required String shiftId,

required BigInt totalMinor,

required BigInt leg1AmountMinor,

required BigInt leg2AmountMinor,

required String leg1Id,

required String leg2Id,

required String leg1IdempotencyKey,

required String leg2IdempotencyKey,

required int nowUtcMs,

}) async {

assert(leg1AmountMinor + leg2AmountMinor == totalMinor);

// STEP 1: Persist Order & Legs to WAL in a single SQLite transaction

await db.transaction(() async {

await db.insertOrder(

OrdersCompanion.insert(

id: orderId,

shiftId: shiftId,

totalMinor: leg1AmountMinor + leg2AmountMinor,

taxMinor: BigInt.zero,

mdrMinor: BigInt.zero,

refundableRemainingMinor: totalMinor,

status: OrderStatus.locked,

createdAtMs: BigInt.from(nowUtcMs),

updatedAtMs: BigInt.from(nowUtcMs),

),

);

await db.insertPaymentLeg(

PaymentLegsCompanion.insert(

id: leg1Id,

orderId: orderId,

legIndex: 0,

idempotencyKey: leg1IdempotencyKey,

tenderType: TenderType.loyaltyWallet,

amountMinor: leg1AmountMinor,

fsmState: PaymentLegState.initiated,

fsmRank: PaymentLegState.initiated.rank,

createdAtMs: BigInt.from(nowUtcMs),

updatedAtMs: BigInt.from(nowUtcMs),

),

);

await db.insertPaymentLeg(

PaymentLegsCompanion.insert(

id: leg2Id,

orderId: orderId,

legIndex: 1,

idempotencyKey: leg2IdempotencyKey,

tenderType: TenderType.edcCard,

amountMinor: leg2AmountMinor,

fsmState: PaymentLegState.initiated,

fsmRank: PaymentLegState.initiated.rank,

createdAtMs: BigInt.from(nowUtcMs),

updatedAtMs: BigInt.from(nowUtcMs),

),

);

});

// STEP 2: Execute Leg 1 (Wallet Reserve / Hold)

await \_advanceLeg(leg1Id, PaymentLegState.inFlight, 1);

final leg1Result = await walletDriver.executeHold(legId: leg1Id, amountMinor: leg1AmountMinor);

if (!leg1Result.success) {

await \_advanceLeg(leg1Id, PaymentLegState.failed, 2);

throw Exception('Leg 1 Pre-auth Hold failed: \${leg1Result.errorMessage}');

}

await \_advanceLeg(leg1Id, PaymentLegState.held, 2, edcRef: leg1Result.reference);

// STEP 3: Execute Leg 2 (EDC Card Charge)

await \_advanceLeg(leg2Id, PaymentLegState.inFlight, 1);

final leg2Result = await edcDriver.executeCapture(legId: leg2Id, amountMinor: leg2AmountMinor);

if (leg2Result.isTimeout) {

// Mark Leg 2 UNKNOWN_TIMEOUT to trigger inquiry verification flow

await \_advanceLeg(leg2Id, PaymentLegState.unknownTimeout, 2);

throw Exception('Leg 2 network timeout. POS locked awaiting recovery resolution.');

}

if (!leg2Result.success) {

// Leg 2 definitively declined -\> Execute compensating reversal on Leg 1

await \_advanceLeg(leg2Id, PaymentLegState.failed, 2);

await \_runCompensatingSaga(leg1Id, leg1Result.reference ?? '');

throw Exception('Leg 2 payment failed. Leg 1 funds released back to customer.');

}

// Both legs succeeded -\> Finalize commits

await \_advanceLeg(leg2Id, PaymentLegState.paid, 2, edcRef: leg2Result.reference);

await \_advanceLeg(leg1Id, PaymentLegState.paid, 3);

}

Future\<void\> \_runCompensatingSaga(String legId, String holdReference) async {

await \_advanceLeg(legId, PaymentLegState.compensating, 4);

final rollbackResult = await walletDriver.executeCompensatingReversal(

legId: legId,

holdRef: holdReference,

);

if (rollbackResult.success) {

await \_advanceLeg(legId, PaymentLegState.reversed, 5);

} else {

// System enters administrative exception status if compensation fails

await \_advanceLeg(legId, PaymentLegState.failed, 5);

}

}

Future\<void\> \_advanceLeg(String legId, PaymentLegState target, int seq, {String? edcRef}) async {

final record = await db.getLegById(legId);

PaymentFsmGuard.assertTransition(

current: record.fsmState,

next: target,

currentSeq: record.serverEventSeq,

incomingSeq: seq,

);

await db.updatePaymentLegState(legId: legId, state: target, seq: seq, edcRef: edcRef);

}

}

## 4.2 Boot Recovery Service (Screen 01 App-Launch Guard)

When AegisTill launches on Screen 01 (Initial App Setup / Register Unlock), it runs a recovery scan across the local WAL. If a previous app instance crashed mid-transaction, leaving records in IN_FLIGHT, UNKNOWN_TIMEOUT, or COMPENSATING, register access is locked until each leg is queried and transitioned to a terminal status.

class BootRecoveryService {

final AppDatabaseInterface db;

final Map\<TenderType, ExternalPaymentDriver\> drivers;

BootRecoveryService({

required this.db,

required this.drivers,

});

Future\<RecoveryReport\> executeStartupRecoveryScan({

required Future\<List\<PaymentLegRecord\>\> Function() fetchOrphanedLegsQuery,

}) async {

final orphanedLegs = await fetchOrphanedLegsQuery();

int recoveredCount = 0;

int unresolvableCount = 0;

for (final leg in orphanedLegs) {

final driver = drivers\[leg.tenderType\];

if (driver == null) {

unresolvableCount++;

continue;

}

try {

if (leg.fsmState == PaymentLegState.compensating) {

// Re-dispatch missing compensating rollback

final res = await driver.executeCompensatingReversal(

legId: leg.id,

holdRef: leg.edcReference ?? '',

);

final nextState = res.success ? PaymentLegState.reversed : PaymentLegState.failed;

PaymentFsmGuard.assertTransition(

current: leg.fsmState,

next: nextState,

currentSeq: leg.serverEventSeq,

incomingSeq: leg.serverEventSeq + 1,

);

await db.updatePaymentLegState(

legId: leg.id,

state: nextState,

seq: leg.serverEventSeq + 1,

);

recoveredCount++;

continue;

}

// For IN_FLIGHT and UNKNOWN_TIMEOUT: Query gateway/EDC using IdempotencyKey

final statusResult = await driver.queryStatus(

idempotencyKey: leg.idempotencyKey,

edcRef: leg.edcReference,

);

PaymentLegState resolvedState;

if (statusResult.success) {

resolvedState = PaymentLegState.paid;

} else if (!statusResult.isTimeout) {

resolvedState = PaymentLegState.failed;

} else {

// Still timing out at gateway level: Keep UNKNOWN_TIMEOUT, block terminal unlock

resolvedState = PaymentLegState.unknownTimeout;

unresolvableCount++;

}

if (resolvedState != leg.fsmState) {

PaymentFsmGuard.assertTransition(

current: leg.fsmState,

next: resolvedState,

currentSeq: leg.serverEventSeq,

incomingSeq: leg.serverEventSeq + 1,

);

await db.updatePaymentLegState(

legId: leg.id,

state: resolvedState,

seq: leg.serverEventSeq + 1,

edcRef: statusResult.reference,

);

recoveredCount++;

}

} catch (e) {

// Unhandled hardware error: Flag for manual intervention on Screen 05

unresolvableCount++;

}

}

return RecoveryReport(

totalOrphans: orphanedLegs.length,

recoveredCount: recoveredCount,

unresolvableCount: unresolvableCount,

canUnlockTerminal: unresolvableCount == 0,

);

}

}

class RecoveryReport {

final int totalOrphans;

final int recoveredCount;

final int unresolvableCount;

final bool canUnlockTerminal;

RecoveryReport({

required this.totalOrphans,

required this.recoveredCount,

required this.unresolvableCount,

required this.canUnlockTerminal,

});

}

# 5. Limitations & Engineering Tradeoffs

## 5.1 Drift Migrations with SQLCipher Encryption

Dynamic schema updates (e.g., adding nullable columns, updating indexes) on encrypted SQLite stores carry specific constraints:

- Standard table alters (ALTER TABLE ADD COLUMN) work normally within Drift migration hooks.

- Table structural updates requiring table rewrites (CREATE TEMPORARY TABLE, copy, DROP original, RENAME) must be wrapped within a dedicated SQLite transaction.

- Every schema bump requires automated migration tests using real SQLCipher fixtures (pre-encrypted SQLite database snapshots) within CI/CD to prevent run-time crypto key derivation errors during migration steps.

## 5.2 WAL Checkpoint Management on High-Volume Terminals

Using PRAGMA synchronous = FULL alongside journal_mode = WAL guarantees crash durability, but write operations cause continuous growth of the -wal disk file.

- If an open read transaction remains active (e.g., an unclosed UI stream subscription), automatic checkpoints will stall, allowing the WAL file to grow to hundreds of megabytes.

- **Resolution:** Implement an explicit maintenance routine during EOD batch close and cash drawer reconciliation:

Future\<void\> performEodMaintenance(AppDatabaseInterface db) async {

// 1. Verify all transactions are synced with the cloud

// 2. Truncate the write-ahead log back to zero bytes

await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');

// 3. Rebuild SQLite B-Tree free pages to clear disk footprint

await db.customStatement('VACUUM;');

}

## 5.3 Distributed Client-Ledger Invariants vs. Cloud Authority

While the terminal maintains a local double-entry ledger to guarantee transactional consistency on-device, this local record does not serve as the final financial authority:

- The cloud ledger maintains authoritative accounting balances across multi-terminal setups sharing the same merchant account.

- In split-brain or network partition scenarios, the local terminal only holds authority over offline cash operations and pre-allocated card sequence limits (STAN numbers).

- Online balances (e.g., QRIS payments or loyalty balances) are mirrored locally for auditing and EOD comparison, but cloud reconciliation overrides terminal states in the event of an EOD discrepancy.
