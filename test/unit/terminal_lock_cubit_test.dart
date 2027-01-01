import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/utils/session_context.dart';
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
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:pos/features/boot_shift/application/terminal_lock_mode.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_bloc.dart';
import 'package:pos/ports/wal_repository_port.dart';

import 'support/store_money_fixtures.dart';

final class _FakeClock implements DualClock {
  @override
  int monotonicMs = 20000;

  @override
  int serverSyncedMs = 1735000000000;

  @override
  int get clockDriftMs => 0;

  @override
  void syncServerTime(int serverEpochMs) => serverSyncedMs = serverEpochMs;
}

final class _InMemoryWal implements WalRepositoryPort {
  ShiftSession? savedShift;
  final List<ExceptionEvent> savedExceptions = <ExceptionEvent>[];
  final List<Order> heldOrders = <Order>[
    Order(
      tax: idrTax,
      id: 'ord-held-1',
      receiptNumber: '20261201001',
      shiftId: 'shift-1',
      operatorId: 'op-cashier',
      subtotalMinor: const Money(35000, idr),
      discountMode: DiscountMode.none,
      discountMinor: zeroIdr,
      netTaxableMinor: const Money(35000, idr),
      taxMinor: const Money(3850, idr),
      cashRoundingMinor: zeroIdr,
      mdrMinor: zeroIdr,
      totalMinor: const Money(38850, idr),
      refundableRemainingMinor: const Money(38850, idr),
      status: OrderStatus.values.first,
      version: 1,
      createdAtServerMs: 1735000000000,
      updatedAtServerMs: 1735000000000,
    ),
  ];

  @override
  Future<void> saveShiftSession(ShiftSession shift) async {
    savedShift = shift;
  }

  @override
  Future<void> cancelLockedOrder(Order order) async {}

  @override
  Future<List<String>> getOpenSplitOrderIds() async => const <String>[];

  @override
  Future<List<Order>> getCompletedOrders(String shiftId) async => const <Order>[];

  @override
  Future<List<Order>> getHeldOrders(String shiftId) async => heldOrders;

  @override
  Future<void> saveExceptionEvent(ExceptionEvent event) async {
    savedExceptions.add(event);
  }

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
  Future<void> enqueueOfflineItem(OfflineQueueItem item) async {}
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
  Future<ShiftSession?> getActiveShift() async => savedShift;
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
  Future<List<ExceptionEvent>> getOpenExceptions() async => const <ExceptionEvent>[];
  @override
  Future<Order?> getOrderById(String orderId) async => null;
  @override
  Future<TerminalConfig?> getTerminalConfig() async => null;
  @override
  Future<List<PaymentLeg>> getUnresolvedLegs() async => const <PaymentLeg>[];
  @override
  Future<void> saveEodReconciliation(EodReconciliation reconciliation) async {}

  @override
  Future<EodReconciliation?> getLatestEodReconciliation() async => null;
  @override
  Future<void> updatePaymentLeg(PaymentLeg leg) async {}
}

void main() {
  final cashier = Operator(
    id: 'op-cashier',
    displayName: 'Budi Santoso',
    shortName: 'Budi S.',
    role: OperatorRole.staff,
    pinHash: Sha256Hasher.digestHex('op-cashier:111111'),
  );
  final supervisor = Operator(
    id: 'op-sup',
    displayName: 'Siti Rahayu',
    shortName: 'Siti R.',
    role: OperatorRole.supervisor,
    pinHash: Sha256Hasher.digestHex('op-sup:654321'),
  );
  const openShift = ShiftSession(
    id: 'shift-1',
    terminalId: 'POS-01',
    batchNumber: 42,
    batchStatus: BatchStatus.open,
    ownerOperatorId: 'op-cashier',
    activeOperatorId: 'op-cashier',
    openingFloatMinor: Money(500000, idr),
    status: ShiftStatus.open,
    openedAtServerMs: 1735000000000,
    openedAtMonotonicMs: 1000,
  );

  test('locks shift preserving batch and held orders, then unlocks via owner PIN', () async {
    final clock = _FakeClock();
    final wal = _InMemoryWal();
    final session = SessionContext(walRepository: wal);
    final lockout = PinLockoutBloc(
      currency: idr,
      dualClock: clock,
      walRepository: wal,
      terminalId: 'POS-01',
      overrideSigningSecret: 'secret-v1',
      autoStartTicker: false,
    );
    final bloc = TerminalLockBloc(
      initialShift: openShift,
      operators: <Operator>[cashier, supervisor],
      walRepository: wal,
      sessionContext: session,
      lockoutBloc: lockout,
      clock: clock,
    );
    addTearDown(() async {
      await bloc.close();
      await lockout.close();
      session.dispose();
    });

    bloc.add(const TerminalLockShiftRequested());
    await pumpEventQueue();
    expect(wal.savedShift?.status, ShiftStatus.locked);
    expect(wal.savedShift?.batchStatus, BatchStatus.open);
    expect(wal.heldOrders.length, 1);
    expect(bloc.state.heldOrdersCount, 1);

    for (final d in <String>['1', '1', '1', '1', '1', '1']) {
      bloc.add(TerminalLockPinDigitPressed(d));
    }
    bloc.add(const TerminalLockPinSubmitted());
    await pumpEventQueue();
    expect(bloc.state.isUnlocked, isTrue);
    expect(wal.savedShift?.status, ShiftStatus.open);
    expect(wal.savedShift?.activeOperatorId, 'op-cashier');
    expect(session.activeOperator?.id, 'op-cashier');
  });

  test('supervisor takeover reassigns activeOperatorId and persists WAL audit event', () async {
    final clock = _FakeClock();
    final wal = _InMemoryWal();
    final session = SessionContext(walRepository: wal);
    final lockout = PinLockoutBloc(
      currency: idr,
      dualClock: clock,
      walRepository: wal,
      terminalId: 'POS-01',
      overrideSigningSecret: 'secret-v1',
      autoStartTicker: false,
    );
    final bloc = TerminalLockBloc(
      initialShift: openShift,
      operators: <Operator>[cashier, supervisor],
      walRepository: wal,
      sessionContext: session,
      lockoutBloc: lockout,
      clock: clock,
    );
    addTearDown(() async {
      await bloc.close();
      await lockout.close();
      session.dispose();
    });

    bloc.add(const TerminalLockShiftRequested());
    await pumpEventQueue();
    bloc.add(const TerminalLockModeSelected(TerminalLockMode.supervisorTakeover));
    await pumpEventQueue();

    for (var attempt = 0; attempt < 4; attempt++) {
      for (final d in <String>['1', '1', '1', '1', '1', '1']) {
        bloc.add(TerminalLockPinDigitPressed(d));
      }
      bloc.add(const TerminalLockPinSubmitted());
      await pumpEventQueue();
      expect(bloc.state.isUnlocked, isFalse);
    }
    expect(lockout.state.tier, PinLockoutTier.cooldown30s);

    clock.monotonicMs += 31000;
    lockout.add(const PinLockoutCountdownRefreshed());
    await pumpEventQueue();
    expect(lockout.state.isKeypadLocked, isFalse);

    for (final d in <String>['6', '5', '4', '3', '2', '1']) {
      bloc.add(TerminalLockPinDigitPressed(d));
    }
    bloc.add(const TerminalLockPinSubmitted());
    await pumpEventQueue();
    expect(bloc.state.isUnlocked, isTrue);
    expect(wal.savedShift?.status, ShiftStatus.open);
    expect(wal.savedShift?.activeOperatorId, 'op-sup');
    expect(session.activeOperator?.id, 'op-sup');
    expect(wal.savedExceptions.length, 1);
    expect(wal.savedExceptions.single.resolvedBySupervisorId, 'op-sup');
  });
}
