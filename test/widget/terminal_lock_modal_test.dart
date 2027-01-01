import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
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
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_bloc.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_lock_modal.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

final class _FakeClock implements DualClock {
  @override
  int get monotonicMs => 10000;
  @override
  int get serverSyncedMs => 1735000000000;
  @override
  int get clockDriftMs => 0;
  @override
  void syncServerTime(int serverEpochMs) {}
}

final class _NoopWal implements WalRepositoryPort {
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
  Future<void> saveExceptionEvent(ExceptionEvent event) async {}
  @override
  Future<void> saveShiftSession(ShiftSession shift) async {}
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
  const lockedShift = ShiftSession(
    id: 'shift-1',
    terminalId: 'POS-01',
    batchNumber: 42,
    batchStatus: BatchStatus.open,
    ownerOperatorId: 'op-cashier',
    activeOperatorId: 'op-cashier',
    openingFloatMinor: Money(500000, idr),
    status: ShiftStatus.locked,
    openedAtServerMs: 1735000000000,
    openedAtMonotonicMs: 1000,
  );

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets('enforces PopScope(canPop: false) and passes a11y '
        'at ${viewport.width.toInt()}x${viewport.height.toInt()}', (tester) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final wal = _NoopWal();
      final clock = _FakeClock();
      final session = SessionContext(walRepository: wal);
      final lockout = PinLockoutBloc(
        currency: idr,
        dualClock: clock,
        walRepository: wal,
        terminalId: 'POS-01',
        overrideSigningSecret: 'secret-v1',
        autoStartTicker: false,
      );
      final lockBloc = TerminalLockBloc(
        initialShift: lockedShift,
        operators: <Operator>[cashier],
        walRepository: wal,
        sessionContext: session,
        lockoutBloc: lockout,
        clock: clock,
      );
      addTearDown(() async {
        await lockBloc.close();
        await lockout.close();
        session.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<PinLockoutBloc>.value(value: lockout),
              BlocProvider<TerminalLockBloc>.value(value: lockBloc),
            ],
            child: Scaffold(
              body: Center(
                child: SingleChildScrollView(
                  child: TerminalLockModal(
                    activeOwnerName: 'Budi Santoso',
                    terminalId: 'POS-01',
                    onScanSupervisorOverrideQr: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      final popScope = tester.widget<PopScope>(find.byType(PopScope).first);
      expect(popScope.canPop, isFalse);
      expect(find.text('Terminal Locked'), findsOneWidget);
      expect(find.textContaining('is paused for'), findsNothing);
      expect(find.textContaining('held order(s) are preserved'), findsNothing);
      expect(find.byKey(const ValueKey<String>('terminal-lock-icon')), findsOneWidget);
      expect(find.text('Owner Unlock'), findsOneWidget);
      expect(find.text('Supervisor Takeover'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('terminal-unlock-submit')), findsNothing);

      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(posTextContrastGuideline));
      } finally {
        semantics.dispose();
      }

      await tester.tap(find.byKey(const ValueKey<String>('lock-mode-owner')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey<String>('terminal-unlock-submit')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('lock-back-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey<String>('terminal-unlock-submit')), findsNothing);
      expect(find.byKey(const ValueKey<String>('terminal-lock-icon')), findsOneWidget);
    });
  }
}
