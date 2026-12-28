import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/utils/session_context.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/eod_reconciliation.dart';
import 'package:aegistill_mpos/domain/entities/exception_event.dart';
import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/entities/offline_queue_item.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/entities/refund_record.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:aegistill_mpos/domain/ledger/sha256_hasher.dart';
import 'package:aegistill_mpos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:aegistill_mpos/features/boot_shift/application/terminal_lock_mode.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/terminal_lock_cubit.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter_test/flutter_test.dart';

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
      id: 'ord-held-1',
      receiptNumber: '20261201001',
      shiftId: 'shift-1',
      operatorId: 'op-cashier',
      subtotalMinor: 35000,
      discountMode: DiscountMode.none,
      discountMinor: 0,
      netTaxableMinor: 35000,
      taxMinor: 3850,
      cashRoundingMinor: 0,
      mdrMinor: 0,
      totalMinor: 38850,
      refundableRemainingMinor: 38850,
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
    required List<LedgerEntry> ledgerEntries,
  }) async {}
  @override
  Future<void> checkpointWalTruncate() async {}
  @override
  Future<void> commitOrderAndLegs({
    required Order order,
    required List<OrderLineItem> lineItems,
    required List<PaymentLeg> legs,
  }) async {}
  @override
  Future<void> enqueueOfflineItem(OfflineQueueItem item) async {}
  @override
  Future<List<CatalogItem>> getActiveCatalogItems() async => const <CatalogItem>[];
  @override
  Future<List<Operator>> getActiveOperators() async => const <Operator>[];
  @override
  Future<ShiftSession?> getActiveShift() async => savedShift;
  @override
  Future<List<LedgerEntry>> getLedgerEntriesForOrder(String orderId) async => const <LedgerEntry>[];
  @override
  Future<List<PaymentLeg>> getLegsForOrder(String orderId) async => const <PaymentLeg>[];
  @override
  Future<OfflineCapSnapshot> getOfflineCapSnapshot({
    required String? maskedCardHash,
    required int nowMonotonicMs,
  }) async =>
      const OfflineCapSnapshot(queuedCount: 0, cumulativeExposureMinor: 0, cardAttemptsLastHour: 0);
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
  Future<void> updatePaymentLeg(PaymentLeg leg) async {}
}

void main() {
  final cashier = Operator(
    id: 'op-cashier',
    displayName: 'Budi Santoso',
    shortName: 'Budi S.',
    role: OperatorRole.cashier,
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
    openingFloatMinor: 500000,
    status: ShiftStatus.open,
    openedAtServerMs: 1735000000000,
    openedAtMonotonicMs: 1000,
  );

  test('locks shift preserving batch and held orders, then unlocks via owner PIN', () async {
    final clock = _FakeClock();
    final wal = _InMemoryWal();
    final session = SessionContext(walRepository: wal);
    final lockout = PinLockoutCubit(
      dualClock: clock,
      walRepository: wal,
      terminalId: 'POS-01',
      overrideSigningSecret: 'secret-v1',
      autoStartTicker: false,
    );
    final cubit = TerminalLockCubit(
      initialShift: openShift,
      operators: <Operator>[cashier, supervisor],
      walRepository: wal,
      sessionContext: session,
      lockoutCubit: lockout,
      clock: clock,
    );
    addTearDown(() async {
      await cubit.close();
      await lockout.close();
      session.dispose();
    });

    await cubit.lockShift();
    expect(wal.savedShift?.status, ShiftStatus.locked);
    expect(wal.savedShift?.batchStatus, BatchStatus.open);
    expect(wal.heldOrders.length, 1);
    expect(cubit.state.heldOrdersCount, 1);

    for (final d in <String>['1', '1', '1', '1', '1', '1']) {
      cubit.appendDigit(d);
    }
    final unlocked = await cubit.submitPin();
    expect(unlocked, isTrue);
    expect(wal.savedShift?.status, ShiftStatus.open);
    expect(wal.savedShift?.activeOperatorId, 'op-cashier');
    expect(session.activeOperator?.id, 'op-cashier');
  });

  test('supervisor takeover reassigns activeOperatorId and persists WAL audit event', () async {
    final clock = _FakeClock();
    final wal = _InMemoryWal();
    final session = SessionContext(walRepository: wal);
    final lockout = PinLockoutCubit(
      dualClock: clock,
      walRepository: wal,
      terminalId: 'POS-01',
      overrideSigningSecret: 'secret-v1',
      autoStartTicker: false,
    );
    final cubit = TerminalLockCubit(
      initialShift: openShift,
      operators: <Operator>[cashier, supervisor],
      walRepository: wal,
      sessionContext: session,
      lockoutCubit: lockout,
      clock: clock,
    );
    addTearDown(() async {
      await cubit.close();
      await lockout.close();
      session.dispose();
    });

    await cubit.lockShift();
    cubit.setMode(TerminalLockMode.supervisorTakeover);

    // Cashier PIN rejected in supervisor takeover mode and escalates lockout
    for (var attempt = 0; attempt < 4; attempt++) {
      for (final d in <String>['1', '1', '1', '1', '1', '1']) {
        cubit.appendDigit(d);
      }
      expect(await cubit.submitPin(), isFalse);
    }
    expect(lockout.state.tier, PinLockoutTier.cooldown30s);

    // Clear cooldown via monotonic advance and authorize with supervisor PIN
    clock.monotonicMs += 31000;
    lockout.refreshCountdown();
    expect(lockout.state.isKeypadLocked, isFalse);

    for (final d in <String>['6', '5', '4', '3', '2', '1']) {
      cubit.appendDigit(d);
    }
    expect(await cubit.submitPin(), isTrue);
    expect(wal.savedShift?.status, ShiftStatus.open);
    expect(wal.savedShift?.activeOperatorId, 'op-sup');
    expect(session.activeOperator?.id, 'op-sup');
    expect(wal.savedExceptions.length, 1);
    expect(wal.savedExceptions.single.resolvedBySupervisorId, 'op-sup');
  });
}
