# Self-Healing Enterprise mPOS & EDC Orchestration Engine

# 1. Executive Summary & Product Vision

AegisTill is an industrial-grade mobile Point-of-Sale (mPOS) and Electronic Data Capture (EDC) orchestration engine built for high-throughput retail enterprises, food and beverage franchises, and distributed field-service merchants. In high-density commerce environments, the primary vector of revenue degradation, register lockup, and customer churn is not infrastructural uptime at the cloud layer, but edge transaction fragility: physical link interruptions, peripheral hardware lockups, telemetry desynchronization, unhandled payment gateway states, and race conditions across multi-tender payments.

Traditional mPOS software models treat network connectivity as a persistent baseline and edge hardware peripherals as deterministic peripherals. AegisTill operates under an inverted premise: the edge network is intermittently partitioned, local mobile runtimes crash arbitrarily, serial/Bluetooth links drop packets silently, and external payment terminals fail non-deterministically.

The core differentiator of AegisTill is the elevation of financial atomicity, automated failure reconciliation, and hardware peripheral fault tolerance to first-class UI/UX paradigms. Instead of obscuring transient states behind ambiguous loading indicators or stranding cashiers in unresolvable terminal loops, AegisTill integrates transactional durability directly into the register experience. Every payment state transition, hardware command, and balance modification is treated as an immutable journal entry backed by rigorous mathematical guarantees, absolute offline operational bounds, and deterministic self-healing recovery workflows.

# 2. Complete 19 Failure Modes Coverage Matrix

The following operational matrix details the nineteen edge failure scenarios encountered in physical and hybrid payment orchestration, mapping each failure to its dedicated interface state, underlying architectural mitigation, and automated recovery resolution.

| Failure Mode | Primary Screen | Technical Mechanism | Recovery Outcome |
|----|----|----|----|
| Timeout after charge request | Transaction Resolution Screen | Client dispatches request via HTTP/TCP with an immutable UUIDv7 idempotency key. A network cut occurs before receipt of response packet. Local state transitions to RESOLVING_TIMEOUT. An exponential backoff background poller probes the status endpoint while pinging the reverse proxy. | Terminal executes zero-drift reconciliation: if the acquirer processed the charge, the transaction transitions monotonically to PAID and prints a receipt. If the intent is confirmed uncaptured or missing at the acquirer, the client fires an auto-reversal/cancel instruction and releases the register UI. |
| Duplicate retries | Active Tender HUD | Cashier double-taps "Charge", or a transport glitch retries an un-acknowledged inflight request. The gateway rejects secondary invocations matching the unique UUIDv7 payload within a 24-hour TTL window (HTTP 409 Conflict or identical cached payload replay). | Hardware debounces taps at 750ms; client-side SQLite guarantees uniqueness through an idempotency_key UNIQUE database constraint. Redundant taps safely join the existing in-flight Future without generating secondary debit authorizations. |
| Out-of-order webhooks and polling | Order Settlement View | Slow payment capture returns a terminal polling status of PENDING at \$T+20s\$. Meanwhile, an asynchronous websocket webhook reports PAID at \$T+22s\$. A delayed polling response subsequently lands at \$T+24s\$ carrying an obsolete PENDING state. | FSM evaluates state transitions against a monotonic sequence counter (seq_id). Transitions are strictly forward-only: CREATED (0) -\> AUTHORIZING (1) -\> PENDING (2) -\> PAID (3) -\> SETTLED (4). The late PENDING (2) payload is dropped as an illegal descending transition, preventing state reversion. |
| Offline queue drift | Sync & Reconciliation Drawer | Device operates offline under store policy. Stored offline authorizations exceed the cumulative risk cap (\$1,000) or individual TTL (4 hours). Replay against clearing gateway encounters expired cards or insufficient funds. | Background sync worker replays intents sorted by monotonic local sequence. If an authorization fails on replay, the system isolates the failed record into an OFFLINE_REJECTED ledger, triggers an automated write-off journal entry, alerts the store manager via audit push, and suppresses terminal lockup. |
| Concurrent balance spend | Split-Bill Balance Screen | Customer attempts dual spend across two split-tender checkout lanes using the same proprietary gift/store card, or a balance debit races an online reload/withdrawal API call. | Central ledger applies row-level distributed locking (SELECT FOR UPDATE) on the balance record alongside version-based Optimistic Concurrency Control (OCC). The second transaction reading version \$V_N\$ detects \$V\_{N+1}\$, aborts execution, and renders an immediate CONCURRENT_MUTATION_REJECTED notification. |
| Single-column balance drift | Ledger Integrity Diagnostic | A legacy or poorly isolated merchant balance uses a mutable single column (UPDATE balances SET amount = amount - 100). A crash between the ledger write and audit logging corrupts the audit trail. | AegisTill mandates an immutable double-entry micro-ledger. Balances are derived projections of an append-only transaction table. Every spend writes a balanced debit and credit row; sum validation asserts \$\sum(\text{Debits}) - \sum(\text{Credits}) = 0\$. Inconsistencies lock the partition and generate a differential ledger patch. |
| Split-tender partial failure | Multi-Tender Orchestrator | A customer splits an \$80 order across a \$30 digital gift voucher, \$20 loyalty points, and \$30 card payment. The voucher and points capture successfully, but the card reader returns DECLINED: INSUFFICIENT_FUNDS. | Orchestrator invokes an atomic compensation saga. The successful voucher and loyalty legs are placed in RESERVING_HOLD. Upon the card decline, the saga executes automatic rollback compensations (RELEASE_HOLD) for legs 1 and 2, or retains holds for a 120-second user grace window allowing an alternative secondary payment method. |
| Rounding drift on fees and splits | Bill Breakdown Modal | An order totaling \$100.00 is split identically three ways (\$33.3333... per seat) with an asymmetric 11% service fee and 10% VAT, leading to fractional penny discrepancies upon aggregation. | Calculations execute strictly in minor currency units (int64 cents/pence). Division utilizes the Hare/Niemeyer largest-remainder method: base splits resolve to 3333, 3333, and 3334 cents. Aggregates are mathematically invariant: \$\sum \text{Seat Amounts} \equiv \text{Total Chargeable Amount}\$. Zero fractional cents leak into gateway payloads. |
| Interrupted card read | Peripheral Status Overlay | Customer pulls EMV chip card during APDU exchange, or simultaneously taps two NFC-enabled payment cards resulting in an ISO 14443 collision (COLLISION_DETECTED). | The Hardware Abstraction Layer (HAL) captures low-level reader error flags (0x6A80, CHIP_PULL_EARLY), cancels the in-flight EMV session context, emits an audible alert, and transitions the UX to a distinct CARD_READ_FAILED_RETRY screen without tearing down the underlying checkout cart state. |
| Post-approval printer failure | Physical Receipt Fallback Screen | Acquirer authorization returns APPROVED: 00, balance is debited, but the integrated thermal printer reports PAPER_OUT, PLATEN_OPEN, or loses Bluetooth connection mid-cut. | Payment state is committed to disk as PAID_UNPRINTED. Checkout process does not fail or void the payment. UI immediately diverts to a high-priority recovery screen displaying digital receipt QR generation, SMS/Email delivery inputs, and an asynchronous "Retry Print After Paper Reload" daemon. |
| Late QRIS/QR settlement | Dynamic QR Canvas | Cashier displays dynamic QR code with a 120-second expiration. Customer authorizes payment through their banking application at second 122; terminal local timer expires and returns UI to idle cart. | Webhook gateway catches the late settlement notification, maps the immutable dynamic merchant reference (RRN), and correlates it to the recently invalidated cart. The client background sync catches the push notification, recovers the cart from EXPIRED to SETTLED_POST_EXPIRY, and notifies the cashier with an audible "Late Payment Received" event. |
| Terminal clock skew | System Security Alert Modal | POS terminal battery dies, causing device real-time clock (RTC) to reset to Unix epoch or drift backward by 30 minutes, violating TLS certificate validation and JWT nbf/exp constraints. | On boot and every 15 minutes, AegisTill fetches trusted epoch timestamps via NTP / authenticated HTTPS Date headers, computing a monotonic delta (clock_offset_ms). All cryptographic signatures, token expiries, and WAL entries use System.nanoTime() + offset, neutralizing local device clock drift. |
| Crash before EDC acknowledgement | Cold-Boot Recovery Modal | Customer card dipped; physical EDC displays "APPROVED". Before the EDC can return the serial/Bluetooth frame back to Flutter, the mobile POS OS terminates the app due to Low Memory Killer (LMK). | On restart, the boot sequence reads the WAL. Finding an unresolved TERMINAL_IN_FLIGHT record, the app connects to the EDC via HAL and dispatches an ISO-8583 message 0x320 (Batch Query / Last Transaction Status). If confirmed, local state updates to PAID; if unconfirmed, it dispatches an ISO 0x400 reversal. |
| Void vs. refund cutoff | Settlement Manager Drawer | Cashier attempts to cancel an erroneous charge at 23:58. The acquirer executes end-of-day batch settlement at 00:00. A legacy void request submitted at 00:01 gets rejected by the acquirer with BATCH_ALREADY_CLOSED. | FSM manages a local settlement boundary tracker. When an operation is initiated, it evaluates batch status. If the batch closed, the engine auto-transforms the requested VOID into a POST_SETTLEMENT_REFUND pipeline, prompting the cashier for refund credentials while enforcing global refund caps. |
| End-of-day batch mismatch | EOD Reconciliation Report | Acquirer reports 1,420 transactions totaling \$45,800.00; local POS database records 1,422 transactions totaling \$45,860.00 due to two un-cleared offline store-and-forward intents. | The settlement module executes an automated two-way diff against the acquirer's cleared settlement file. Discrepant transactions are isolated into an AUDIT_UNSETTLED_DISCREPANCY report. Cashiers are provided itemized mismatch rows, preventing silent write-offs or blind batch acceptance. |
| Device swap, SIM swap, or rooted device | Security Attestation Blocked Screen | POS application cloned to an unmanaged personal phone, or an attacker installs a Magisk root cloak to inspect API payloads and hook payment verification methods. | On startup, the security engine queries Android Play Integrity / iOS App Attest, verifies device fingerprint bindings stored in hardware KeyStore, and checks for binary tampering via freerasp. If attestation fails, cryptographic keys are wiped from memory, and the device enters a hard brick-out mode. |
| PIN brute force and velocity spikes | Terminal Lockout Screen | Fraudulent actor repeatedly attempts incorrect supervisor override PINs or conducts high-velocity \$1.00 card verification attempts to test stolen credit card numbers. | Velocity engine maintains an encrypted rate-limit bucket in local secure storage. Three failed PIN entries lock the screen for 5 minutes; five failed attempts invalidate the cached operator session. Card velocity filters drop repeat PAN entries exceeding 3 attempts in 60 seconds per terminal. |
| Mid-flight account freeze or KYC downgrade | Compliance Lockout Modal | Merchant bank account is frozen or flagged for compliance during active trade. Inbound customer refunds must process, but outbound charges are rejected with MERCHANT_SUSPENDED. | The client API transport decodes gateway error codes into fine-grained compliance capabilities (CHARGE_DISABLED, REFUND_ALLOWED). Outbound checkout flows are cleanly disabled with informative cashier messaging, while reverse-tender and refund capabilities remain active for audit balancing. |
| Forced app update during active payment | Seamless Background Download HUD | Google Play or Enterprise MDM pushes a mandatory app update and attempts to kill the process while the payment modal is awaiting NFC card capture. | AegisTill binds the checkout sequence to an explicit Android Foreground Service (PaymentProcessingService) with START_NOT_STICKY and holds a partial WakeLock. The OS update daemon is deferred until the state machine transitions out of the atomic payment loop to IDLE. |

# 3. Core Architecture Pillars

+---------------------------------------------------------------------------------------+

\| PRESENTATION LAYER \|

\| CheckoutBloc \| MultiTenderBloc \| RecoveryOrchestratorBloc \| PeripheralBloc \|

+---------------------------------------------------------------------------------------+

│

▼

+---------------------------------------------------------------------------------------+

\| APPLICATION DOMAIN \|

\| +─────────────────────────+ +───────────────────────────+ \|

\| │ Monotonic Payment FSM │ │ Double-Entry Micro-Ledger │ \|

\| │ (Forward-only seq_id) │ │ (Minor units, OCC ver.) │ \|

\| +─────────────────────────+ +───────────────────────────+ \|

+---------------------------------------------------------------------------------------+

│

▼

+---------------------------------------------------------------------------------------+

\| DATA & DURABILITY LAYER \|

\| +───────────────────────────────────────────────────────────────────────────────+ \|

\| │ Encrypted SQLite (Drift + SQLCipher) with Write-Ahead Logging │ \|

\| │ \[wal_checkpoint(TRUNCATE)\] • \[Strict Foreign Keys\] • \[PRAGMA key\] │ \|

\| +───────────────────────────────────────────────────────────────────────────────+ \|

+---------------------------------------------------------------------------------------+

│

┌─────────────────────────┴─────────────────────────┐

▼ ▼

+----------------------------------+ +------------------------------------+

\| HARDWARE ABSTRACTION LAYER \| \| ZERO-TRUST PLATFORM CORE \|

\| • EdcDriver (ISO-8583 / SPdH) \| \| • Hardware Keystore (AES-256-GCM) \|

\| • ReceiptPrinterDriver (ESC-POS)\| \| • Root / Hook Detection (freeRASP)\|

\| • MockFaultInjectionDriver \| \| • Monotonic Server Clock Sync \|

+----------------------------------+ +------------------------------------+

## 3.1 Local Write-Ahead Log (WAL)

Transactional integrity relies on an encrypted SQLite relational engine managed via Drift and SQLCipher. In AegisTill, no network transmission, peripheral dispatch, or UI success state may occur prior to transactional intent serialization into the local database.

The local storage engine enforces:

1.  PRAGMA journal_mode = WAL; — Write-Ahead Logging allows continuous reads concurrently with pending writes.

2.  PRAGMA synchronous = FULL; — Commits guarantee cache flushes to physical flash memory before control is returned to the Dart event loop, mitigating data corruption during hardware power-loss events.

3.  UUIDv7 Primary Keys — Time-ordered, monotonic 128-bit identifiers, enabling high-performance B-tree indexing while guaranteeing global client-side uniqueness without network roundtrips.

// Core Drift WAL Implementation

import 'dart:typed_data';

import 'package:drift/drift.dart';

class PaymentIntents extends Table {

TextColumn get id =\> text()(); // UUIDv7

TextColumn get idempotencyKey =\> text().unique()();

Int64Column get amountMinor =\> int64()();

TextColumn get currency =\> text().withLength(min: 3, max: 3)();

TextColumn get state =\> text()(); // Monotonic FSM State

IntColumn get sequenceId =\> integer()();

TextColumn get tenderType =\> text()();

TextColumn get edcReference =\> text().nullable()();

TextColumn get payloadJson =\> text()();

DateTimeColumn get createdAt =\> dateTime()();

DateTimeColumn get updatedAt =\> dateTime()();

@override

Set\<Column\> get primaryKey =\> {id};

}

class LedgerEntries extends Table {

TextColumn get id =\> text()(); // UUIDv7

TextColumn get transactionId =\> text().references(PaymentIntents, \#id)();

TextColumn get accountId =\> text()();

Int64Column get debitMinor =\> int64().withDefault(const Constant(0))();

Int64Column get creditMinor =\> int64().withDefault(const Constant(0))();

IntColumn get ledgerVersion =\> integer()();

DateTimeColumn get timestamp =\> dateTime()();

@override

Set\<Column\> get primaryKey =\> {id};

}



Prior to dispatching an execution signal to a physical EDC terminal or remote acquiring API, the CheckoutBloc writes a record to PaymentIntents with state INTENT_RECORDED. The return of the SQLite synchronous write is the gating dependency for initiating external side effects.

## 3.2 Monotonic Finite State Machine (FSM)

Payment processing systems fall out of sync when asynchronous inputs (such as polling timeouts, out-of-order Webhook deliveries, or user abort commands) overwrite terminal states. AegisTill prevents regression through a Monotonic Finite State Machine, where every operational state has a strictly incrementing sequence value.

 \[CREATED\] (seq_id: 0)

│

▼

\[AUTHORIZING\] (seq_id: 1)

│

┌─────┴──────────────┐

▼ ▼

\[PENDING\] (seq_id: 2) \[FAILED\] (seq_id: 5)

│ ▲

├────────────────────┤

▼ │

\[PAID\] (seq_id: 3) ────┘

│

▼

\[SETTLED\] (seq_id: 4)



Transitions are governed by an invariant rule: a record with sequence ID \$S\_{\text{existing}}\$ may only be updated by a payload with sequence ID \$S\_{\text{incoming}}\$ if and only if \$S\_{\text{incoming}} \> S\_{\text{existing}}\$ and the edge is explicitly permitted in the transition matrix.

enum PaymentState {

created(0),

authorizing(1),

pending(2),

paid(3),

settled(4),

failed(5),

reversed(6);

final int seqId;

const PaymentState(this.seqId);

}

class FsmEngine {

static const Map\<PaymentState, Set\<PaymentState\>\> \_validTransitions = {

PaymentState.created: {PaymentState.authorizing, PaymentState.failed},

PaymentState.authorizing: {PaymentState.pending, PaymentState.paid, PaymentState.failed},

PaymentState.pending: {PaymentState.paid, PaymentState.failed, PaymentState.reversed},

PaymentState.paid: {PaymentState.settled, PaymentState.reversed},

PaymentState.settled: {},

PaymentState.failed: {},

PaymentState.reversed: {},

};

static bool canTransition(PaymentState current, PaymentState next) {

if (next.seqId \<= current.seqId && next != PaymentState.failed && next != PaymentState.reversed) {

return false; // Rejects monotonic regression

}

return \_validTransitions\[current\]?.contains(next) ?? false;

}

}



Any API response or background worker attempting to update an order from PAID (3) to PENDING (2) is ignored, and the anomalous attempt is written to the diagnostic trace.

## 3.3 Double-Entry Micro-Ledger & Integer Math

To prevent balance drift, currency truncation errors, and floating-point rounding hazards (e.g., IEEE 754 precision issues), AegisTill strictly enforces:

1.  Integer Arithmetic: All currency calculations operate on 64-bit signed integers (int64) representing the minor currency denomination (cents, pence, satoshis).

2.  Double-Entry Invariance: Money is never created or destroyed; it is moved. Every financial transaction writes a set of ledger entries where the total debits equal the total credits:

\$\$\sum \text{Debits} - \sum \text{Credits} = 0\$\$

3.  Banker’s Rounding & Largest Remainder Rule: Currency division operations (such as tax calculations or bill-splitting) round to the nearest even integer (MidpointRounding.toEven). Fractional remainders are pooled and assigned sequentially to line items ordered by initial value to guarantee exact penny equivalence without loss.

class CurrencyMath {

static List\<int\> splitEvenly(int totalMinor, int parts) {

if (parts \<= 0) throw ArgumentError("Parts must be \> 0");

final int base = totalMinor \~/ parts;

final int remainder = totalMinor % parts;

return List\<int\>.generate(parts, (index) {

return base + (index \< remainder ? 1 : 0);

});

}

static int applyBasisPoints(int amountMinor, int basisPoints) {

// 1 Basis Point = 0.01% = 0.0001. Formula: (Amount \* Bps) / 10,000

final BigInt numerator = BigInt.from(amountMinor) \* BigInt.from(basisPoints);

final BigInt denominator = BigInt.from(10000);

final BigInt quotient = numerator \~/ denominator;

final BigInt rem = numerator % denominator;

// Banker's Rounding: round to nearest even on exact halfway

if (rem \* BigInt.two \> denominator) {

return (quotient + BigInt.one).toInt();

} else if (rem \* BigInt.two == denominator) {

return (quotient.isEven ? quotient : quotient + BigInt.one).toInt();

}

return quotient.toInt();

}

}



Optimistic Concurrency Control (OCC) protects ledger records: every read-modify-write operation asserts that version_id == fetched_version. If a concurrent process has updated the record, an OptimisticLockException is thrown, aborting the mutation and triggering a deterministic ledger re-evaluation.

## 3.4 Hardware Abstraction Layer (HAL)

AegisTill decouples domain payment services from specific physical vendor hardware via an abstract interface layer. Drivers translate abstract POS primitives into concrete binary or ASCII frames (such as ISO-8583, SPdH, or ESC/POS), with full support for Bluetooth Classic, BLE, USB-Serial, and TCP/IP connectivity.

The architecture includes a comprehensive fault-injection testing driver that allows engineers to programmatically trigger real-world failure dynamics during development and end-to-end testing.

// Unified Hardware Driver Interfaces

abstract class EdcDriver {

Future\<void\> initialize();

Stream\<PeripheralStatus\> get statusStream;

Future\<EdcResponse\> dispatchSale({

required String transactionId,

required int amountMinor,

required String currency,

});

Future\<bool\> dispatchVoid({

required String originalReference,

required String approvalCode,

});

Future\<void\> abortCurrentOperation();

}

abstract class ReceiptPrinterDriver {

Future\<void\> printReceipt(ReceiptDocument document);

Future\<PrinterStatus\> checkStatus();

}

// Fault Injection Driver for Verification

enum InjectedFault {

none,

dropConnectionPreAuth,

dropConnectionPostAuth,

paperJamMidPrint,

corruptedApduResponse,

bufferOverrunTimeout

}

class FaultInjectionEdcDriver implements EdcDriver {

InjectedFault activeFault = InjectedFault.none;

@override

Future\<EdcResponse\> dispatchSale({

required String transactionId,

required int amountMinor,

required String currency,

}) async {

if (activeFault == InjectedFault.dropConnectionPostAuth) {

await Future.delayed(const Duration(milliseconds: 1200));

// Simulates EDC capture success while killing the transport pipe

throw TransportLinkLostException("RS232/Bluetooth link dropped unexpectedly.");

}

// Normal mocked workflow

return EdcResponse(

isSuccess: true,

approvalCode: "APP091",

rrn: "000918231201",

responseCode: "00",

);

}

@override

dynamic noSuchMethod(Invocation invocation) =\> super.noSuchMethod(invocation);

}

## 3.5 Zero-Trust Terminal Posture

Because mPOS hardware operates in unmonitored physical environments, AegisTill treats the host operating system and execution environment as untrusted:

1.  Device Identity & Hardware-Backed Keystore: Upon onboarding, an asymmetric elliptic curve key pair (secp256r1) is generated inside the Android Keystore or iOS Secure Enclave. The private key never leaves the hardware security module (HSM). Every outbound API request carries a payload signature header (X-Signature-Ed25519 or ECDSA) signed by this key, alongside an enterprise enrollment token.

2.  Binary Tamper Resistance & Environment Attestation: Integration with freeRASP checks on app initialization and background resumes for:

    - Root access, su binaries, or unconstrained superuser privileges.

    - Active debugging environments (ptrace, developer mode).

    - Dynamic binary instrumentation hooks (Frida, Xposed).

    - Untrusted installer sources or repackaged application signatures.\
      Detection of anomalous platform flags immediately wipes cached cryptographic session tokens, halts state machine execution, and locks the interface into a secure failure state.

3.  Strict PII/PAN Redaction: To conform with PCI-DSS guidelines, PAN data never enters general-purpose application memory unmasked. Primary account numbers (PAN) are truncated to the first 6 and last 4 characters (BIN\*\*\*\*\*\*LAST4). Memory representations of ephemeral track data utilize typed buffers (Uint8List) that are overwritten with zeroed bytes immediately after serialization into downstream hardware frames.

4.  Monotonic Server Clock Synchronization: The app neutralizes device real-time clock tampering by maintaining an in-memory clock skew tracker. Every authenticated API handshake returns a trusted UTC timestamp. The application calculates:

\$\$\Delta\_{\text{offset}} = T\_{\text{server}} - (T\_{\text{local_send}} + \frac{T\_{\text{local_receive}} - T\_{\text{local_send}}}{2})\$\$

All transaction events and crypto-tokens are timestamped using DateTime.now().toUtc() + offset, preventing device clock rollback attacks from bypassing token validation windows.

# 4. Recommended Flutter Stack & Free Sandbox APIs

## 4.1 Production Stack Dependencies

The table below lists the production-grade Flutter packages required to build AegisTill's financial resilience engine:

| Package | Purpose & Justification |
|----|----|
| drift (v2.16.0+) | Type-safe, high-performance SQLite abstraction layer with first-class reactive stream integration and support for complex schema migrations. |
| sqlcipher_flutter_libs | Provides native SQLite compilation with full 256-bit AES database file encryption for data-at-rest PCI compliance. |
| flutter_bloc (v8.1.0+) | Predictable, event-driven state management that cleanly maps state transitions to finite state machine (FSM) sequence steps. |
| dio (v5.4.0+) | HTTP client featuring deep interceptor chaining, global timeout manipulation, and automated certificate pinning pipelines. |
| flutter_secure_storage | Hardware-backed key-value storage wrapper interacting directly with Android Keystore and iOS Keychain. |
| freerasp | Enterprise-grade runtime application self-protection (RASP) identifying rooted devices, hooks, debuggers, and runtime tampered builds. |
| uuid | Monotonic UUIDv7 generation engine enabling time-sortable local transaction identities with minimal index fragmentation. |
| decimal | Precision base-10 numerical representations ensuring intermediate arithmetic remains unaffected by binary floating-point rounding bugs. |

## 4.2 Sandbox APIs & Integration Endpoints

AegisTill provides verified interoperability with the following free developer sandbox environments:

### Xendit Sandbox API

- Purpose: Dynamic QRIS code rendering, asynchronous payment webhooks, and e-wallet balance debits.

- Documentation / Signup: https://dashboard.xendit.co/register

- Key Verification Surface: Simulates delayed webhook delivery, dynamic QR expiration, and webhook retry sequences via the Developer Dashboard Webhook Test Suite.

### Midtrans Sandbox API

- Purpose: Core-API integration for card authorizations, 3DS challenges, and multi-tender aggregation.

- Documentation / Signup: https://dashboard.midtrans.com/

- Key Verification Surface: Custom simulator endpoints that trigger forced declines, fraud validation failures, and network timeouts by specifying explicit test credit card sequences (e.g., 4811-1111-1111-1114 for simulate-timeout).

### Stripe Terminal Simulated Reader

- Purpose: Testing EMV hardware interactions, card taps, chip dip insertions, APDU session cancellations, and post-authorization auto-reversals.

- Documentation / Setup: https://stripe.com/docs/terminal/payments/setup-reader/simulated

- Key Verification Surface: Programmatically injects reader errors: chip_read_failed, card_removed_too_early, and unconfirmed timeout states directly through the Stripe Terminal Flutter SDK.

# 5. System-Wide Limitations & Architectural Tradeoffs

## 5.1 Local SQLCipher Encryption Overhead vs. Cold-Start Latency

- Tradeoff: Utilizing SQLCipher with 256-bit AES page encryption and 64,000 PBKDF2 key-derivation iterations provides robust data-at-rest protection for stored PAN fragments and ledger transactions. However, this configuration adds a measurable performance penalty on low-spec Android devices (e.g., MediaTek Helio processors): database initialization and primary cipher key derivation take 250ms to 450ms.

- Mitigation Strategy: Key derivation is offloaded to a background Dart isolate during the native splash screen sequence. SQLite database connections are established once per application lifecycle and maintained as an open singleton pool to avoid the expensive overhead of continuous key re-derivation.

## 5.2 Strict Boot Recovery vs. Register Availability During Peak Operations

- Tradeoff: In accordance with zero-loss principles, whenever AegisTill boots from an ungraceful shutdown or crash, it executes an exhaustive WAL scan and triggers ISO-8583 settlement queries to resolve any dangling IN_FLIGHT states. This process can block the cashier interface for 3 to 12 seconds during network recovery.

- Mitigation Strategy: The system provides clear on-screen diagnostics ("Reconciling Last In-Flight Transaction..."). If network queries fail to resolve the state within 8 seconds, the engine commits an internal reconciliation ticket, isolates the affected transaction thread into a background healing queue, releases the UI, and permits standard cash/card operations to continue on alternative channels.

## 5.3 Offline Transaction Caps vs. Acquirer Chargeback Risk

- Tradeoff: Field-service and offline operations permit transactions to be stored in an offline queue. However, every offline transaction accepted without synchronous acquirer authorization shifts 100% of the chargeback and card-decline risk onto the merchant.

- Mitigation Strategy: The local engine enforces strict, configurable offline risk boundaries:

  - Global Offline Ledger Maximum: Capped at \$1,000.00 across all queued items.

  - Maximum Per-Transaction Limit: Capped at \$50.00 per single ticket.

  - Offline Time-to-Live (TTL): 4 hours maximum from transaction creation to server synchronization.

  - High-velocity repeat cards are blocked locally if presented offline more than twice within an hour.

## 5.4 Unified Hardware Abstraction (HAL) vs. Vendor-Specific Features

- Tradeoff: Designing a vendor-agnostic hardware abstraction layer (HAL) requires standardizing APIs across common operations (dispatchSale, dispatchVoid, printReceipt). This approach limits access to proprietary vendor-specific hardware features, such as vendor-specific secondary customer-facing dynamic LCD displays, custom biometric fingerprint sensors, or proprietary sound-wave transaction triggers.

- Mitigation Strategy: The HAL uses an extensible command-envelope pattern. Standard capabilities map to baseline interfaces, while vendor-specific capabilities are queried dynamically via capabilities negotiation:

if (driver.supportsFeature(EdcFeature.secondaryCustomerLcd)) {

driver.executeCustomCommand(SecondaryLcdCommand(displayLines: \["Total: \$42.50"\]));

}



This ensures the core architecture remains portable while allowing platform-specific hardware extensions where needed.
