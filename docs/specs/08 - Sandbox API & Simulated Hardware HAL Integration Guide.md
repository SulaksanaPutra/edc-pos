# 1. Overview & Architecture Role

AegisTill decouples state orchestration from physical and cloud I/O using a Hexagonal Architecture. The business core—governed by a write-ahead log (WAL) and a monotonic finite-state machine (FSM)—never communicates directly with network sockets, vendor SDKs, or hardware drivers. Instead, it defines strict abstraction boundaries via three primary ports:

- PaymentGatewayAdapter: Orchestrates external cloud APIs (Xendit, Midtrans, Stripe) for dynamic QRIS, e-wallet push notifications, card pre-authorizations, status inquiries, and idempotent refunds.

- EdcDriver: Controls point-of-interaction hardware (EMV chip dip, NFC contactless tap, magnetic stripe read, PIN pad entry, and device display prompts).

- ReceiptPrinterDriver: Directs line printers (ESC/POS thermal heads, Bluetooth/USB/serial printers) with deterministic flow control and paper-status sensing.

 +-------------------------------------------------------+

\| AegisTill Core Domain Engine \|

\| +---------------------+ +---------------------+ \|

\| \| Write-Ahead Log \| \<-\> \| Monotonic FSM Core \| \|

\| \| (WAL SQLite Core) \| \| (Strict Transitions\| \|

\| +---------------------+ +---------------------+ \|

+-------------------------------------------------------+

\| \| \|

\[Gateway Adapter Port\] \[EDC Port\] \[Printer Port\]

\| \| \|

+---------v---------+ +---------v-------+ +------v------+

\| PaymentGateway \| \| EdcDriver \| \| Printer \|

\| - Sandbox Mock \| \| - Simulated HAL \| \| - Simulated \|

\| - Cloud BFF Proxy \| \| - PAX / Sunmi \| \| - ESC/POS \|

+-------------------+ +-----------------+ +-------------+

## Deployment Modalities

The Hardware Abstraction Layer (HAL) transparently supports two operational topologies without requiring modifications to the underlying BLoCs or persistence engines:

- **Option 3: All-in-One Smart EDC / mPOS Mode**\
  The Flutter engine executes directly on the secure Android payment terminal (e.g., PAX A920 Pro, Sunmi V2s Plus). The EdcDriver binds via high-speed Android Inter-Process Communication (AIDL) or vendor platform channels to local secure services. The ReceiptPrinterDriver issues raw raster and ESC/POS commands straight to the integrated thermal head through the /dev/ttySx or vendor printer service.

- **Option 2B: Semi-Integrated EDC Companion Mode**\
  The Flutter POS runs on a host tablet, desktop, or web terminal, acting as an Electronic Cash Register (ECR). The exact same EdcDriver interface is backed by a network or Bluetooth companion driver (e.g., TCP socket, WebSocket, or USB-Serial ECR protocol). The core FSM emits high-level commands (requestPayment(amount, invoiceId)), while the driver translates them into serial ECR framing packets (STX/ETX with LRC/CRC16).

# 2. Free Sandbox Payment Providers Mapping

The sandbox layer emulates real-world bank network dynamics, latency spikes, transient failures, and partial settlements.

| Parameter | Xendit Sandbox | Midtrans Sandbox | Stripe Terminal Simulator |
|----|----|----|----|
| **Primary Payment Rails** | Dynamic QRIS, E-Wallets (OVO, DANA, ShopeePay) | Dynamic QRIS, GoPay, Card Authorization | Simulated EMV Chip, Contactless (NFC) Tap |
| **Auth Scheme** | HTTP Basic (base64(secret_key + ':')) | HTTP Basic (base64(server_key + ':')) | Ephemeral Connection Tokens (POST /v1/terminal/connection_tokens) |
| **Idempotency Strategy** | Custom header: Idempotency-Key: \<UUIDv7\> | Native parameter: order_id in request JSON | Unique idempotency_key header per request |
| **Status Verification** | Polling GET /qr_codes/{id}/payments | Polling GET /v2/{order_id}/status | Event-driven reader listener callbacks |
| **Refund Capability** | POST /refunds (Full & Partial) | POST /v2/{order_id}/refund | POST /v1/refunds or reader in-person reversal |
| **Fault Injection Hooks** | Dashboard Webhook Simulator / Delay query params | Midtrans Simulator web UI + reserved card PANs | SDK simulator configs (SimulatedCard, reader disconnect) |

## Xendit Sandbox Integration Specs

- **Dynamic QRIS Endpoint**: POST https://api.xendit.co/qr_codes

  - Payload: {"external_id": "inv_01H...", "type": "DYNAMIC", "currency": "IDR", "amount": 75000}

  - Response contains qr_string rendered via AegisTill's high-contrast QR widget.

- **E-Wallet Direct Charge**: POST https://api.xendit.co/ewallets/charges

  - Payload specifies channel_code (OVO, DANA, SHOPEEPAY) and redirect/callback hooks.

- **Recovery Status Inquiry**: GET https://api.xendit.co/qr_codes/{qr_code_id}/payments

  - Mandatory upon reboot or network timeout to reconcile in-flight transactions prior to user prompts.

- **Webhook Simulator & Chaos Triggers**:

  - Execute simulated payment webhooks via the Xendit Developer Dashboard.

  - *Late Webhook (+15s post-expiry)*: Configure an invoice expiry for 15 seconds, hold the webhook trigger until second 30, and emit qr.payment to verify the FSM routes the funds directly to UNMATCHED_RECONCILIATION_LOG.

  - *Out-of-Order Delivery*: Emit PENDING status update after the PAID payload has already been confirmed.

## Midtrans Sandbox Integration Specs

- **Unified Charge Endpoint**: POST https://api.sandbox.midtrans.com/v2/charge

  - Supports payment_type: qris, gopay, or credit_card.

- **Boot Recovery & Status Inquiry**: GET https://api.sandbox.midtrans.com/v2/{order_id}/status

  - Provides deterministic status fields: transaction_status (settlement, pending, expire, deny, cancel).

- **Pre-Settlement Void**: POST https://api.sandbox.midtrans.com/v2/{order_id}/cancel

- **Post-Settlement Refund**: POST https://api.sandbox.midtrans.com/v2/{order_id}/refund

- **Simulator Usage**:

  - Load dynamic QRIS and GoPay payloads into the online Midtrans Payment Simulator to trigger synchronous settlement webhooks.

  - Card testing using reserved card PANs (e.g., 4811111111111114 for standard 3DS approvals, 4811111111111112 for forced 3DS challenge timeouts, and 4811111111111113 for hard merchant fraud declines).

## Stripe Terminal Simulated Card Reader Specs

- **Reader Simulation Mode**: Configured by setting simulated: true when calling discoverReaders.

- **SimulatedCard Configurations**:

  - Standard Visa Contactless: Simulates nominal NFC tap.

  - Standard Mastercard Chip: Simulates EMV contact insertion.

  - card_removed_too_early: Triggers an instant abort during the READING_CHIP phase.

  - declined_by_issuer: Returns a decline code mid-authorization to test rollback hooks.

# 3. Dio Network Layer & Enterprise Interceptors

The network engine uses Dio augmented with specialized enterprise interceptors that implement strict safety guarantees.

## Production-Ready Dart Implementation

import 'dart:async';

import 'dart:convert';

import 'dart:io';

import 'dart:math';

import 'package:dio/dio.dart';

// ---------------------------------------------------------------------------

// 1. Idempotency Interceptor

// Injects WAL-persisted UUIDv7 on every state-mutating request.

// ---------------------------------------------------------------------------

class IdempotencyInterceptor extends Interceptor {

@override

void onRequest(RequestOptions options, RequestInterceptorHandler handler) {

final method = options.method.toUpperCase();

if (const \['POST', 'PUT', 'PATCH', 'DELETE'\].contains(method)) {

if (!options.headers.containsKey('Idempotency-Key')) {

final idempotencyKey = \_resolveIdempotencyKey(options);

options.headers\['Idempotency-Key'\] = idempotencyKey;

}

}

handler.next(options);

}

String \_resolveIdempotencyKey(RequestOptions options) {

if (options.extra.containsKey('wal_uuidv7')) {

return options.extra\['wal_uuidv7'\] as String;

}

// Fallback: Generate valid UUIDv7 using current time and cryptographic randomness

final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;

final random = Random.secure();

final randomBytes = List\<int\>.generate(10, (\_) =\> random.nextInt(256));

final timeHex = nowMs.toRadixString(16).padLeft(12, '0');

final randHex = randomBytes.map((b) =\> b.toRadixString(16).padLeft(2, '0')).join();

final p1 = timeHex.substring(0, 8);

final p2 = timeHex.substring(8, 12);

final p3 = '7\${randHex.substring(1, 4)}';

final p4 = '\${((int.parse(randHex.substring(4, 6), radix: 16) & 0x3f) \| 0x80).toRadixString(16)}\${randHex.substring(6, 8)}';

final p5 = randHex.substring(8, 20);

return '\$p1-\$p2-\$p3-\$p4-\$p5';

}

}

// ---------------------------------------------------------------------------

// 2. Monotonic Clock Interceptor

// Derives drift offset against RFC 7231 server timestamps to protect monotonic FSM.

// ---------------------------------------------------------------------------

class MonotonicClockInterceptor extends Interceptor {

static int \_clockOffsetMs = 0;

static int get clockOffsetMs =\> \_clockOffsetMs;

static DateTime get correctedUtcTime =\>

DateTime.now().toUtc().add(Duration(milliseconds: \_clockOffsetMs));

@override

void onResponse(Response response, ResponseInterceptorHandler handler) {

\_syncClock(response.headers.value(HttpHeaders.dateHeader));

handler.next(response);

}

@override

void onError(DioException err, ErrorInterceptorHandler handler) {

\_syncClock(err.response?.headers.value(HttpHeaders.dateHeader));

handler.next(err);

}

void \_syncClock(String? serverDateStr) {

if (serverDateStr == null \|\| serverDateStr.isEmpty) return;

try {

final serverDateTime = HttpDate.parse(serverDateStr);

final localUtc = DateTime.now().toUtc();

\_clockOffsetMs = serverDateTime.millisecondsSinceEpoch - localUtc.millisecondsSinceEpoch;

} catch (\_) {

// Gracefully ignore unparseable date headers

}

}

}

// ---------------------------------------------------------------------------

// 3. PII Redaction Log Interceptor

// Scrubs PANs, CVVs, PIN blocks, and credentials prior to emitting diagnostic logs.

// ---------------------------------------------------------------------------

class PiiRedactionLogInterceptor extends Interceptor {

static final RegExp \_panPattern = RegExp(r'\b(?:\d\[ -\]\*?){13,19}\b');

static final RegExp \_cvvPattern = RegExp(r'''("\|')?(?:cvv\|cvc\|cid)("\|')?\s\*\[:=\]\s\*("\|')?\d{3,4}("\|')?''', caseSensitive: false);

static final RegExp \_pinPattern = RegExp(r'''("\|')?(?:pin\|pin_block)("\|')?\s\*\[:=\]\s\*("\|')?\[^"',\s\]+("\|')?''', caseSensitive: false);

static final RegExp \_authPattern = RegExp(r'(Basic\|Bearer)\s+\[A-Za-z0-9+/=.\_-\]+', caseSensitive: false);

@override

void onRequest(RequestOptions options, RequestInterceptorHandler handler) {

\_printRedacted('\[DIO REQUEST\] \${options.method} -\> \${options.uri}');

\_printRedacted('Headers: \${\_redactHeaders(options.headers)}');

if (options.data != null) {

\_printRedacted('Payload: \${\_redactString(options.data.toString())}');

}

handler.next(options);

}

@override

void onResponse(Response response, ResponseInterceptorHandler handler) {

\_printRedacted('\[DIO RESPONSE\] \${response.statusCode} \<- \${response.requestOptions.uri}');

if (response.data != null) {

\_printRedacted('Response Data: \${\_redactString(response.data.toString())}');

}

handler.next(response);

}

@override

void onError(DioException err, ErrorInterceptorHandler handler) {

\_printRedacted('\[DIO ERROR\] \[\${err.response?.statusCode}\] \${err.type} \<- \${err.requestOptions.uri}');

if (err.response?.data != null) {

\_printRedacted('Error Response Data: \${\_redactString(err.response!.data.toString())}');

}

handler.next(err);

}

Map\<String, dynamic\> \_redactHeaders(Map\<String, dynamic\> headers) {

final sanitized = Map\<String, dynamic\>.from(headers);

for (final key in sanitized.keys) {

if (key.toLowerCase() == 'authorization') {

sanitized\[key\] = '\[REDACTED_CREDENTIALS\]';

}

}

return sanitized;

}

String \_redactString(String input) {

var out = input.replaceAllMapped(\_panPattern, (m) {

final digits = m.group(0)!.replaceAll(RegExp(r'\D'), '');

if (digits.length \>= 13 && digits.length \<= 19) {

return '\${digits.substring(0, 6)}\${'\*' \* (digits.length - 10)}\${digits.substring(digits.length - 4)}';

}

return m.group(0)!;

});

out = out.replaceAll(\_cvvPattern, '"cvv":"\*\*\*"');

out = out.replaceAll(\_pinPattern, '"pin":"\[REDACTED_PIN_BLOCK\]"');

out = out.replaceAll(\_authPattern, r'\$1 \[REDACTED_AUTH\]');

return out;

}

void \_printRedacted(String line) {

// ignore: avoid_print

print(line);

}

}

// ---------------------------------------------------------------------------

// 4. Chaos Network Interceptor

// Injects deterministic faults into pre-production runtimes.

// Compile-time excluded in production builds.

// ---------------------------------------------------------------------------

class ChaosNetworkInterceptor extends Interceptor {

ChaosScenario currentScenario = ChaosScenario.none;

int retryCounter = 0;

@override

Future\<void\> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {

const isChaosEnabled = bool.fromEnvironment('ENABLE_CHAOS', defaultValue: false);

if (!isChaosEnabled \|\| currentScenario == ChaosScenario.none) {

return handler.next(options);

}

switch (currentScenario) {

case ChaosScenario.chargeTimeoutSeverReceived:

// Delay past typical client read timeout, then drop connection

await Future.delayed(const Duration(milliseconds: 3500));

return handler.reject(

DioException(

requestOptions: options,

type: DioExceptionType.receiveTimeout,

error: const SocketException('Server accepted payload, but client connection reset by peer.'),

),

);

case ChaosScenario.duplicateRetryVerification:

retryCounter++;

if (retryCounter == 1) {

// Sever first call abruptly; expect client WAL to issue secondary attempt with same Idempotency-Key

return handler.reject(

DioException(

requestOptions: options,

type: DioExceptionType.connectionError,

error: const SocketException('Broken pipe on wire write.'),

),

);

}

// Second call passes downstream

return handler.next(options);

case ChaosScenario.kycMerchantFreeze:

return handler.reject(

DioException(

requestOptions: options,

type: DioExceptionType.badResponse,

response: Response(

requestOptions: options,

statusCode: 403,

data: {

'error_code': 'MERCHANT_OUTBOUND_FROZEN',

'message': 'Account KYC review required. Outbound settlements paused.',

},

),

),

);

default:

return handler.next(options);

}

}

@override

Future\<void\> onResponse(Response response, ResponseInterceptorHandler handler) async {

const isChaosEnabled = bool.fromEnvironment('ENABLE_CHAOS', defaultValue: false);

if (!isChaosEnabled \|\| currentScenario == ChaosScenario.none) {

return handler.next(response);

}

if (currentScenario == ChaosScenario.outOfOrderPendingAfterPaid) {

// Simulate reverse order arrival: return pending payload first, buffer paid payload

final originalData = response.data;

if (originalData is Map\<String, dynamic\> && originalData\['status'\] == 'PAID') {

final delayedResponse = Response(

requestOptions: response.requestOptions,

statusCode: 200,

data: Map\<String, dynamic\>.from(originalData)..\['status'\] = 'PAID',

);

// Mutate current response to return PENDING immediately

response.data = Map\<String, dynamic\>.from(originalData)..\['status'\] = 'PENDING';

handler.next(response);

// Deliver true PAID event after 2500ms

unawaited(Future.delayed(const Duration(milliseconds: 2500), () {

// Emitted to the event bus or webhook listener

EventBus.instance.fire(delayedResponse.data);

}));

return;

}

}

handler.next(response);

}

}

enum ChaosScenario {

none,

chargeTimeoutSeverReceived,

duplicateRetryVerification,

outOfOrderPendingAfterPaid,

kycMerchantFreeze,

}

class EventBus {

static final EventBus instance = EventBus.\_();

EventBus.\_();

final \_controller = StreamController\<dynamic\>.broadcast();

Stream\<dynamic\> get stream =\> \_controller.stream;

void fire(dynamic event) =\> \_controller.add(event);

}



# 4. Simulated Hardware HAL & Chaos Fault-Injector Drivers

To test state recovery when physical terminals glitch, disconnect, or power down, all low-level hardware operations are abstracted behind pure Dart contracts and driven by deterministic simulators.

## Hardware Abstraction Layer Implementation

import 'dart:async';

import 'dart:io';

// ===========================================================================

// EDC CONTRACTS & SIMULATOR

// ===========================================================================

enum EdcState {

idle,

waitingForCard,

readingChip,

pinEntryRequired,

authorizing,

approved,

declined,

failed,

}

enum EdcChaosFault {

none,

earlyChipPull,

multiCardNfcClash,

hardCrashBeforeAck,

}

class EdcTransactionResult {

final bool isSuccess;

final String? authCode;

final String? maskedPan;

final String? errorCode;

final String? errorMessage;

const EdcTransactionResult.approved({

required this.authCode,

required this.maskedPan,

}) : isSuccess = true,

errorCode = null,

errorMessage = null;

const EdcTransactionResult.rejected({

required this.errorCode,

required this.errorMessage,

}) : isSuccess = false,

authCode = null,

maskedPan = null;

}

abstract class EdcDriver {

Stream\<EdcState\> get stateStream;

Future\<EdcTransactionResult\> startTransaction({

required int amountInCents,

required String invoiceId,

});

Future\<void\> abortCurrentTransaction();

Future\<void\> dispose();

}

class SimulatedEdcDriver implements EdcDriver {

final StreamController\<EdcState\> \_stateController = StreamController\<EdcState\>.broadcast();

EdcChaosFault activeFault = EdcChaosFault.none;

bool \_aborted = false;

@override

Stream\<EdcState\> get stateStream =\> \_stateController.stream;

@override

Future\<EdcTransactionResult\> startTransaction({

required int amountInCents,

required String invoiceId,

}) async {

\_aborted = false;

// Phase 1: Card Insertion / Detection

\_emit(EdcState.waitingForCard);

await \_tick(600);

if (\_aborted) return const EdcTransactionResult.rejected(errorCode: 'ABORTED', errorMessage: 'User aborted');

if (activeFault == EdcChaosFault.multiCardNfcClash) {

\_emit(EdcState.failed);

return const EdcTransactionResult.rejected(

errorCode: 'NFC_COLLISION_MULTI_CARD',

errorMessage: 'Multiple contactless cards detected. Present one card only.',

);

}

// Phase 2: Chip Read

\_emit(EdcState.readingChip);

await \_tick(800);

if (\_aborted) return const EdcTransactionResult.rejected(errorCode: 'ABORTED', errorMessage: 'User aborted');

if (activeFault == EdcChaosFault.earlyChipPull) {

\_emit(EdcState.failed);

return const EdcTransactionResult.rejected(

errorCode: 'EMV_EARLY_CARD_REMOVAL',

errorMessage: 'Chip card removed before transaction finished.',

);

}

// Phase 3: Online Authorization

\_emit(EdcState.authorizing);

await \_tick(1000);

if (\_aborted) return const EdcTransactionResult.rejected(errorCode: 'ABORTED', errorMessage: 'User aborted');

// Phase 4: Power Drop Simulation

if (activeFault == EdcChaosFault.hardCrashBeforeAck) {

// Simulate unrecoverable power cut immediately after terminal-side approval

exit(0);

}

// Nominal Settlement

\_emit(EdcState.approved);

return const EdcTransactionResult.approved(

authCode: 'APX-993821',

maskedPan: '481111\*\*\*\*\*\*1114',

);

}

@override

Future\<void\> abortCurrentTransaction() async {

\_aborted = true;

\_emit(EdcState.idle);

}

@override

Future\<void\> dispose() async {

await \_stateController.close();

}

void \_emit(EdcState state) {

if (!\_stateController.isClosed) {

\_stateController.add(state);

}

}

Future\<void\> \_tick(int millis) =\> Future.delayed(Duration(milliseconds: millis));

}

// ===========================================================================

// PRINTER CONTRACTS & SIMULATOR

// ===========================================================================

enum PrinterChaosFault {

none,

paperOut,

lidOpen,

lowBatteryDisconnect,

}

abstract class ReceiptPrinterDriver {

Future\<void\> printEscPosRaster(List\<int\> bytes);

Future\<bool\> checkPaperStatus();

}

class SimulatedPrinterDriver implements ReceiptPrinterDriver {

PrinterChaosFault activeFault = PrinterChaosFault.none;

final List\<List\<int\>\> printHistory = \[\];

@override

Future\<void\> printEscPosRaster(List\<int\> bytes) async {

// Check initial mechanical interlocks

if (activeFault == PrinterChaosFault.lidOpen) {

throw const FileSystemException('PL_PRINTER_LID_OPEN: The thermal head platen latch is disengaged.');

}

if (activeFault == PrinterChaosFault.paperOut) {

throw const FileSystemException('PL_PRINTER_PAPER_OUT: Out of paper sensor triggered.');

}

// Simulate mechanical head sweep latency (15ms per line byte block)

final chunkDelay = (bytes.length / 64).clamp(100, 1500).toInt();

await Future.delayed(Duration(milliseconds: chunkDelay));

// Mid-flight power or transport fault injection

if (activeFault == PrinterChaosFault.lowBatteryDisconnect) {

throw const SocketException('IO_PRINTER_POWER_COLLAPSE: Voltage sag during motor rotation.');

}

// Success: store raw byte payload for deterministic golden test assertions

printHistory.add(List\<int\>.unmodifiable(bytes));

}

@override

Future\<bool\> checkPaperStatus() async {

return activeFault != PrinterChaosFault.paperOut;

}

}

## Swapping to Production Hardware

Switching to bare-metal hardware requires binding the exact same interface contracts to an OS transport bridge. The core state machines, view models, and domain layers remain untouched.

import 'dart:async';

import 'package:flutter/services.dart';

class ProductionEdcDriver implements EdcDriver {

static const MethodChannel \_platform = MethodChannel('com.aegistill.pos/edc_hardware');

static const EventChannel \_events = EventChannel('com.aegistill.pos/edc_telemetry');

final StreamController\<EdcState\> \_stateController = StreamController\<EdcState\>.broadcast();

StreamSubscription? \_eventSub;

ProductionEdcDriver() {

\_eventSub = \_events.receiveBroadcastStream().listen((dynamic event) {

if (event is Map) {

final stateStr = event\['state'\] as String?;

final state = \_mapToEdcState(stateStr);

\_stateController.add(state);

}

});

}

@override

Stream\<EdcState\> get stateStream =\> \_stateController.stream;

@override

Future\<EdcTransactionResult\> startTransaction({

required int amountInCents,

required String invoiceId,

}) async {

try {

final Map\<dynamic, dynamic\>? res = await \_platform.invokeMethod('startEmvPayment', {

'amount': amountInCents,

'invoiceId': invoiceId,

});

if (res != null && res\['status'\] == 'APPROVED') {

return EdcTransactionResult.approved(

authCode: res\['authCode'\] as String? ?? 'N/A',

maskedPan: res\['maskedPan'\] as String? ?? '\*\*\*\*',

);

}

return EdcTransactionResult.rejected(

errorCode: res?\['errorCode'\] as String? ?? 'DECLINED',

errorMessage: res?\['errorMessage'\] as String? ?? 'Transaction Declined',

);

} on PlatformException catch (e) {

return EdcTransactionResult.rejected(

errorCode: e.code,

errorMessage: e.message ?? 'Platform communication error',

);

}

}

@override

Future\<void\> abortCurrentTransaction() async {

await \_platform.invokeMethod('abortPayment');

}

@override

Future\<void\> dispose() async {

await \_eventSub?.cancel();

await \_stateController.close();

}

EdcState \_mapToEdcState(String? stateStr) {

switch (stateStr) {

case 'WAITING_FOR_CARD': return EdcState.waitingForCard;

case 'READING_CHIP': return EdcState.readingChip;

case 'PIN_ENTRY': return EdcState.pinEntryRequired;

case 'AUTHORIZING': return EdcState.authorizing;

case 'APPROVED': return EdcState.approved;

default: return EdcState.failed;

}

}

}



# 5. End-to-End Verification Checklist

The following matrix maps the 19 standard operational and edge-case failure modes to reproducible test triggers and asserts exact system responses within the AegisTill runtime.

| ID | Failure Mode Description | Trigger / Injection Hook | Expected Passing App Behavior |
|----|----|----|----|
| **FM-01** | Client Socket Sever on QRIS Init | Drop connection during POST /qr_codes | UI shows retry dialog. No dangling WAL entry marked as pending. |
| **FM-02** | Gateway Timeout post QR Gen | Inject 504 on POST /qr_codes | FSM remains in uncommitted state; safe retry generated with new UUIDv7. |
| **FM-03** | User Cancels Dynamic QRIS | User taps "Back to Menu" before scan | Local FSM enters CANCELED. Emits void request to gateway in background. |
| **FM-04** | QRIS Payment Post-Expiry | Xendit Webhook Simulator (+15s late) | App does not mark invoice paid. Enters UNMATCHED_RECONCILIATION_LOG. |
| **FM-05** | Duplicate Gateway Webhooks | Webhook Simulator fired 2x with identical payload | Second payload identified by unique payment_id and acknowledged (200 OK) without side effects. |
| **FM-06** | Out-of-Order Webhooks (PENDING after PAID) | ChaosScenario.outOfOrderPendingAfterPaid | FSM stays in PAID. Interceptor ignores downgrade to PENDING. |
| **FM-07** | Clock Drift via Manipulated Device Time | Manually advance device clock by +4 hours | MonotonicClockInterceptor syncs drift offset. Expiry calculated against RFC 7231 server time. |
| **FM-08** | E-Wallet Direct Push Expiry | Midtrans Simulator GoPay unpaid timeout | App transitions cleanly from waiting screen to PAYMENT_EXPIRED dialog. |
| **FM-09** | Card EMV Early Chip Pull | activeFault = EdcChaosFault.earlyChipPull | FSM flags EARLY_CHIP_PULL. UI instructs cashier to re-insert without charging card. |
| **FM-10** | Dual NFC Contactless Clash | activeFault = EdcChaosFault.multiCardNfcClash | UI sounds alert chime and displays: "Present one card only". |
| **FM-11** | Power-Cut Pre-Ack (exit(0)) | activeFault = EdcChaosFault.hardCrashBeforeAck | App boots to recovery loop, queries gateway, and confirms order is closed. |
| **FM-12** | Thermal Printer Lid Open | activeFault = PrinterChaosFault.lidOpen | Shows "Printer Cover Open" banner with non-blocking retry button. Transaction remains intact. |
| **FM-13** | Thermal Printer Paper Run-Out | activeFault = PrinterChaosFault.paperOut | UI offers reprint or digital e-receipt upload. Never voids an approved charge. |
| **FM-14** | Mid-Print Voltage Drop | activeFault = PrinterChaosFault.lowBatteryDisconnect | Hardware logs spool offset. Cashier alerted to verify printout completeness. |
| **FM-15** | Partial Refund Exceeds Remainder | Call POST /refunds with amount \> balance | Blocked at repository layer. Gateway rejects with 422 UNPROCESSABLE_ENTITY. |
| **FM-16** | Merchant Account KYC Frozen | ChaosScenario.kycMerchantFreeze (403) | POS halts checkout, locks payment options, and alerts manager immediately. |
| **FM-17** | Duplicate Request Replay | ChaosScenario.duplicateRetryVerification | Primary failure retried with identical Idempotency-Key. Gateway deduplicates charge. |
| **FM-18** | Corrupted Local WAL Database | Emulate file truncation on pos_journal.db | Secondary journal replication recovery restores state from remote snapshot. |
| **FM-19** | Cashier App Kill during Offline Sync | Force-kill Flutter engine while syncing queues | SQLite WAL rollbacks ensure transactions are cleanly committed or fully rolled back. |

# 6. Security & Sandbox-to-Production Tradeoffs

## Gateway Secret Architecture: The Backend-for-Frontend (BFF) Pattern

Under no circumstances should production gateway API Secret Keys (e.g., xnd_production\_..., Mid-server-..., or Stripe Restricted API Keys) be embedded, baked, compiled, or loaded into the Flutter client binary.

 +-----------------------+

\| AegisTill Flutter \|

\| Client Binary \|

+-----------------------+

\|

HTTPS / mTLS

\[Client App Authorization\]

\|

+-----------v-----------+

\| AegisTill Cloud BFF \| \<--- Holds Gateway API Secret Keys

\| (Node / Go / Java) \| \<--- Verifies Inbound Webhook Signatures

+-----------------------+ \<--- Runs Optimistic Balance Locks

\|

Secure Network Bus

\|

+-----------v-----------+

\| Payment Gateway \|

\| (Xendit/Midtrans/...) \|

+-----------------------+



1.  **Attack Vector**: Embedding secret keys inside mobile binaries allows attackers to extract credentials using static tools like apktool or memory inspectors like Frida.

2.  **Mitigation (BFF Pattern)**: All outbound gateway mutations originate from an authorized client request to an internal enterprise Backend-for-Frontend (BFF). The BFF validates the caller's JWT/session, appends gateway secret keys stored in secure cloud key-management vaults, and proxies requests downstream.

3.  **Inbound Webhook Verification**: The BFF receives raw webhook payloads, computes HMAC-SHA256 signatures using configured webhook secrets, and serializes state transitions directly into persistent message queues.

4.  **Optimistic Concurrency Guards**: The BFF enforces optimistic database locking on refund budgets (remaining_refundable_cents) to block concurrent double-refund attacks.

## Dead-Code Elimination & Tree-Shaking Guardrails

To prevent simulated drivers, fault-injection hooks, and logging overhead from leaking into production, all chaos code paths are protected by compile-time constant expressions.

// Compile-time environment definition

const bool kEnableChaos = bool.fromEnvironment('ENABLE_CHAOS', defaultValue: false);

PaymentGatewayAdapter resolveGatewayAdapter(Dio secureDio) {

if (kEnableChaos) {

// Registered solely when running test runners or sandbox flavors

secureDio.interceptors.add(ChaosNetworkInterceptor());

}

return ProductionCloudGatewayAdapter(secureDio);

}

EdcDriver resolveEdcDriver() {

if (kEnableChaos) {

return SimulatedEdcDriver();

}

return ProductionEdcDriver();

}



When building release artifacts:

flutter build apk --release --dart-define=ENABLE_CHAOS=false



The Dart AOT (Ahead-of-Time) compiler evaluates kEnableChaos as a constant false value. The Dead Code Elimination (DCE) optimization step completely strips out ChaosNetworkInterceptor, SimulatedEdcDriver, SimulatedPrinterDriver, and all associated mock scenarios from the resulting application binary, preserving optimal performance and binary hygiene.
