import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';
import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/offline_queue_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/order_void.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/application/boot_recovery_phase.dart';
import 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_result_state.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import 'support/store_money_fixtures.dart';

final class _FakeDualClock implements DualClock {
  int _monotonic = 1000;
  int _server = 1735000000000;

  @override
  int get monotonicMs => _monotonic;

  @override
  int get serverSyncedMs => _server;

  @override
  int get clockDriftMs => 0;

  void advanceMonotonic(int ms) => _monotonic += ms;

  void tamperWallClock(int ms) => _server += ms;

  @override
  void syncServerTime(int serverEpochMs) => _server = serverEpochMs;
}

final class _FakeWalRepo implements WalRepositoryPort {
  final List<PaymentLeg> unresolved = <PaymentLeg>[];
  final List<PaymentLeg> updatedLegs = <PaymentLeg>[];
  final List<ExceptionEvent> savedExceptions = <ExceptionEvent>[];

  @override
  Future<List<PaymentLeg>> getUnresolvedLegs() async => List<PaymentLeg>.of(unresolved);

  @override
  Future<void> updatePaymentLeg(PaymentLeg leg) async => updatedLegs.add(leg);

  @override
  Future<void> saveExceptionEvent(ExceptionEvent event) async => savedExceptions.add(event);

  @override
  Future<void> appendLedgerBatch(List<LedgerEntry> entries) async {}

  @override
  Future<void> applyRefundWithOcc({
    required RefundRecord refund,
    required int expectedVersion,
  }) async {}

  @override
  Future<void> commitReversalRequest({
    required ExceptionEvent request,
    required int expectedVersion,
  }) async {}

  @override
  Future<void> applyVoidWithOcc({
    required OrderVoid orderVoid,
    required int expectedVersion,
  }) async {}

  @override
  Future<void> checkpointWalTruncate() async {}

  @override
  Future<void> markOrderPaid(Order order) async {}

  @override
  Future<void> commitOrderAndLegs({
    required Order order,
    required List<OrderLineItem> lineItems,
    required List<PaymentLeg> legs,
  }) async {}

  @override
  Future<List<CatalogItemCategory>> getActiveCatalogCategories() async =>
      const <CatalogItemCategory>[];

  @override
  Future<List<CatalogItem>> getActiveCatalogItems() async => const <CatalogItem>[];

  @override
  Future<List<Operator>> getActiveOperators() async => const <Operator>[];

  @override
  Future<int> getNextBatchNumber() async => 1;

  @override
  Future<ShiftSession?> getActiveShift() async => null;

  @override
  Future<void> cancelLockedOrder(Order order) async {}

  @override
  Future<List<String>> getOpenSplitOrderIds() async => const <String>[];

  @override
  Future<List<Order>> getCompletedOrders(String shiftId) async => const <Order>[];

  @override
  Future<List<Order>> getHeldOrders(String shiftId) async => const <Order>[];

  @override
  Future<List<LedgerEntry>> getLedgerEntriesForOrder(String orderId) async => const <LedgerEntry>[];

  @override
  Future<List<PaymentLeg>> getPaidLegsInBatch(int batchNumber) async => const <PaymentLeg>[];

  @override
  Future<void> settleShift({
    required ShiftSession shift,
    required EodReconciliation reconciliation,
  }) async {}

  @override
  Future<List<PaymentLeg>> getLegsForOrder(String orderId) async => const <PaymentLeg>[];

  @override
  Future<OfflineCapSnapshot> getOfflineCapSnapshot({
    required String? maskedCardHash,
    required int nowMonotonicMs,
  }) async => const OfflineCapSnapshot(
    queuedCount: 0,
    cumulativeExposureMinor: zeroIdr,
    cardAttemptsLastHour: 0,
  );

  @override
  Future<List<OfflineQueueItem>> getOfflineQueue() async => const <OfflineQueueItem>[];

  @override
  Future<List<ExceptionEvent>> getOpenExceptions() async => savedExceptions;

  @override
  Future<Order?> getOrderById(String orderId) async => null;

  @override
  Future<TerminalConfig?> getTerminalConfig() async => null;

  @override
  Future<void> enqueueOfflineItem(OfflineQueueItem item) async {}

  @override
  Future<void> saveEodReconciliation(EodReconciliation reconciliation) async {}

  @override
  Future<EodReconciliation?> getLatestEodReconciliation() async => null;

  @override
  Future<void> saveShiftSession(ShiftSession shift) async {}
}

final class _FakeGateway implements PaymentGatewayPort {
  GatewayPaymentResult nextStatus = const GatewayPaymentResult(
    state: PaymentLegState.paid,
    serverEventSeq: 2,
    approvalCode: 'APR-999',
  );
  bool throwOnQuery = false;

  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async {
    if (throwOnQuery) {
      throw Exception('network timeout');
    }
    return nextStatus;
  }

  @override
  Future<GatewayPaymentResult> authorize(GatewayPaymentRequest request) =>
      throw UnimplementedError();

  @override
  Future<GatewayPaymentResult> commitHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) => throw UnimplementedError();

  @override
  Future<AcquirerClearingSummary> fetchClearingSummary(String batchId) =>
      throw UnimplementedError();

  @override
  Future<GatewayPaymentResult> hold(GatewayPaymentRequest request) => throw UnimplementedError();

  @override
  Future<GatewayPaymentResult> refundPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required Money amountMinor,
    required String reasonCode,
  }) => throw UnimplementedError();

  @override
  Future<GatewayPaymentResult> releaseHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) => throw UnimplementedError();

  @override
  Future<GatewayPaymentResult> voidPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required String reasonCode,
  }) => throw UnimplementedError();
}

PaymentLeg _dirtyLeg() => const PaymentLeg(
  id: 'leg-01',
  orderId: 'ord-01',
  legIndex: 0,
  idempotencyKey: 'idem-01',
  tenderType: TenderType.qris,
  amountMinor: Money(125000, idr),
  fsmState: PaymentLegState.unknownTimeout,
  fsmRank: 20,
  serverEventSeq: 1,
  edcReference: 'REF-01C-88',
  createdAtServerMs: 1735000000000,
  updatedAtServerMs: 1735000000000,
);

void main() {
  test('scanBootWal detects dirty WAL and idempotent inquiry commits PAID', () async {
    final clock = _FakeDualClock();
    final wal = _FakeWalRepo()..unresolved.add(_dirtyLeg());
    final gw = _FakeGateway();
    final bloc = BootRecoveryBloc(
      walRepository: wal,
      paymentGateway: gw,
      dualClock: clock,
      terminalId: 'TERM-01',
      closeSplitPayment: (_) async => false,
      autoStartTicker: false,
    )..add(const BootRecoveryWalScanned());
    await pumpEventQueue();
    expect(bloc.state.phase, BootRecoveryPhase.unresolved);
    expect(bloc.state.canAcknowledge, isFalse);
    expect(bloc.state.canBypass, isFalse);

    bloc.add(const BootRecoveryLegReconciliationRequested());
    await pumpEventQueue();
    expect(bloc.state.phase, BootRecoveryPhase.resolved);
    expect(bloc.state.canAcknowledge, isTrue);
    expect(wal.updatedLegs.single.fsmState, PaymentLegState.paid);

    await bloc.close();
  });

  test(
    'enforces strict 15,000ms monotonic gate immune to wall-clock jump and persists ExceptionEvent',
    () async {
      final clock = _FakeDualClock();
      final wal = _FakeWalRepo()..unresolved.add(_dirtyLeg());
      final gw = _FakeGateway()..throwOnQuery = true;
      final bloc = BootRecoveryBloc(
        walRepository: wal,
        paymentGateway: gw,
        dualClock: clock,
        terminalId: 'TERM-01',
        closeSplitPayment: (_) async => false,
        autoStartTicker: false,
      )..add(const BootRecoveryWalScanned());
      await pumpEventQueue();
      bloc.add(const BootRecoveryLegReconciliationRequested());
      await pumpEventQueue();
      expect(bloc.state.phase, BootRecoveryPhase.inquiryFailed);

      clock
        ..tamperWallClock(60000)
        ..advanceMonotonic(14999);
      bloc.add(const BootRecoveryBypassTimerRefreshed());
      await pumpEventQueue();
      expect(bloc.state.canBypass, isFalse);

      const elevation = SupervisorElevationResult(
        supervisorId: 'sup-01',
        supervisorName: 'Supervisor Sari',
        reasonCode: StructuredReasonCode.bootRecoveryDeferred,
      );
      bloc.add(const BootRecoverySupervisorBypassConfirmed(elevation));
      await pumpEventQueue();
      expect(bloc.state.phase, BootRecoveryPhase.inquiryFailed);
      expect(wal.savedExceptions, isEmpty);

      clock.advanceMonotonic(1);
      bloc.add(const BootRecoveryBypassTimerRefreshed());
      await pumpEventQueue();
      expect(bloc.state.canBypass, isTrue);

      bloc.add(const BootRecoverySupervisorBypassConfirmed(elevation));
      await pumpEventQueue();
      expect(bloc.state.phase, BootRecoveryPhase.bypassed);
      expect(bloc.state.canAcknowledge, isTrue);
      expect(wal.savedExceptions.single.reasonCode, StructuredReasonCode.bootRecoveryDeferred);
      expect(wal.savedExceptions.single.amountMinor, const Money(125000, idr));

      await bloc.close();
    },
  );
}
