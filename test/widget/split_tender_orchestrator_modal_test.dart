import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';
import 'package:pos/domain/entities/checkout_cart_snapshot.dart';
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
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

final class _FakeClock implements DualClock {
  @override
  int get monotonicMs => 5000;
  @override
  int get serverSyncedMs => 1735000000000;
  @override
  int get clockDriftMs => 0;
  @override
  void syncServerTime(int serverEpochMs) {}
}

final class _FakeConnectivity implements ConnectivityPort {
  final StreamController<ConnectivityState> _ctrl = StreamController<ConnectivityState>.broadcast();
  ConnectivityState current = ConnectivityState.online;

  void setState(ConnectivityState next) {
    current = next;
    _ctrl.add(next);
  }

  @override
  Future<ConnectivityState> currentStatus() async => current;

  @override
  Stream<ConnectivityState> get statusStream => _ctrl.stream;

  @override
  Future<void> dispose() => _ctrl.close();
}

final class _FakeWal implements WalRepositoryPort {
  _FakeWal({this.failSave = false});

  final bool failSave;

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
  }) async {
    if (failSave) {
      throw StateError('disk full');
    }
  }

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

CheckoutCartSnapshot _sampleSnapshot() {
  return const CheckoutCartSnapshot(
    pricing: OrderPricingBreakdown(
      depositPaidMinor: zeroIdr,
      tax: idrTax,
      subtotalMinor: Money(100000, idr),
      discountMode: DiscountMode.none,
      discountMinor: zeroIdr,
      netTaxableMinor: Money(100000, idr),
      taxMinor: Money(11000, idr),
      preRoundingTotalMinor: Money(111000, idr),
      cashRoundingMinor: zeroIdr,
      totalMinor: Money(111000, idr),
      mdrMinor: zeroIdr,
      hasCashTender: false,
    ),
  );
}

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'supports Split Evenly, EDC offline guard leg removal, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final conn = _FakeConnectivity();
        var nextId = 1;
        final bloc =
            CheckoutStagingBloc(
              settings: idrStoreMoney,
              connectivityPort: conn,
              walRepository: _FakeWal(),
              clock: _FakeClock(),
              idGenerator: () => 'leg-${nextId++}',
            )..add(
              CheckoutStagingStarted(
                cartSnapshot: _sampleSnapshot(),
                shiftId: 'shift-1',
                operatorId: 'op-1',
                isEdcConnected: true,
              ),
            );
        addTearDown(() async {
          await bloc.close();
          await conn.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: BlocProvider<CheckoutStagingBloc>.value(
              value: bloc,
              child: const Scaffold(body: Center(child: SplitTenderOrchestratorModal())),
            ),
          ),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        expect(find.text('No payments added yet.'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('split-lock-and-pay-btn')), findsNothing);
        expect(find.byKey(const ValueKey<String>('split-add-btn')), findsOneWidget);
        expect(find.text('Add'), findsOneWidget);
        expect(find.text('Remaining'), findsOneWidget);
        expect(find.text('Payment Method'), findsOneWidget);
        expect(find.text('Added Payments'), findsOneWidget);

        final composerFieldFinder = find.descendant(
          of: find.byKey(const ValueKey<String>('split-composer-amount')),
          matching: find.byType(TextField),
        );
        final composerField = tester.widget<TextField>(composerFieldFinder);
        expect(composerField.readOnly, isTrue);
        expect(composerField.keyboardType, TextInputType.none);
        expect(composerField.enableInteractiveSelection, isFalse);
        expect(composerField.showCursor, isFalse);
        expect(composerField.controller?.text, '111.000');
        expect(composerField.decoration?.prefixText, 'Rp ');

        await tester.tap(find.byKey(const ValueKey<String>('keypad-backspace')));
        await tester.pumpAndSettle();
        expect(composerField.controller?.text, '11.100');
        await tester.tap(find.byKey(const ValueKey<String>('keypad-triple-zero')));
        await tester.pumpAndSettle();
        expect(composerField.controller?.text, '11.100.000');
        await tester.tap(find.byKey(const ValueKey<String>('keypad-backspace')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad-backspace')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad-backspace')));
        await tester.pumpAndSettle();
        expect(composerField.controller?.text, '11.100');

        if (viewport.width < 900) {
          await tester.ensureVisible(find.byKey(const ValueKey<String>('split-add-btn')));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byKey(const ValueKey<String>('split-add-btn')));
        await tester.pumpAndSettle();
        expect(bloc.state.legs.length, 1);
        expect(find.text('Payment 1 · Cash'), findsOneWidget);
        expect(find.text('Pay Rp 111.000'), findsOneWidget);

        bloc.add(const CheckoutStagingTenderLegAdded(TenderType.edcCard, amountMinor: 50000));
        await tester.pumpAndSettle();
        if (viewport.width < 900) {
          await tester.ensureVisible(find.byKey(const ValueKey<String>('split-evenly-btn')));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byKey(const ValueKey<String>('split-evenly-btn')));
        await tester.pumpAndSettle();

        expect(bloc.state.legs.length, 2);
        expect(bloc.state.remainingToAllocateMinor, 0);

        expect(find.text('Payment 1 · Cash'), findsOneWidget);
        expect(find.text('Payment 2 · EDC Card'), findsOneWidget);
        expect(find.text('Pay Rp 111.000'), findsOneWidget);
        expect(find.text('REMAINING TO ALLOCATE'), findsNothing);
        expect(find.text('ADD REMAINING TENDER'), findsNothing);
        expect(find.textContaining('Leg 1'), findsNothing);
        expect(find.textContaining('Leg Amount'), findsNothing);
        expect(find.textContaining('Lock & Pay'), findsNothing);

        if (viewport.width >= 900) {
          final payRect = tester.getRect(
            find.byKey(const ValueKey<String>('split-lock-and-pay-btn')),
          );
          final totalsRect = tester.getRect(
            find.byKey(const ValueKey<String>('split-remaining-amount')),
          );
          expect(totalsRect.left, greaterThan(payRect.right));
        }

        bloc.add(const CheckoutStagingEdcConnectionStatusChanged(isConnected: false));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('split-edc-offline-guard')), findsOneWidget);

        final edcLeg = bloc.state.legs.last;
        final removeFinder = find.byKey(ValueKey<String>('remove-leg-${edcLeg.id}'));
        await tester.ensureVisible(removeFinder);
        await tester.pumpAndSettle();
        await tester.tap(removeFinder);
        await tester.pumpAndSettle();
        expect(bloc.state.legs.length, 1);
        expect(find.byKey(const ValueKey<String>('split-edc-offline-guard')), findsNothing);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  testWidgets('tells the cashier when the split order cannot be saved', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final conn = _FakeConnectivity();
    var nextId = 1;
    final bloc =
        CheckoutStagingBloc(
          settings: idrStoreMoney,
          connectivityPort: conn,
          walRepository: _FakeWal(failSave: true),
          clock: _FakeClock(),
          idGenerator: () => 'leg-${nextId++}',
        )..add(
          CheckoutStagingStarted(
            cartSnapshot: _sampleSnapshot(),
            shiftId: 'shift-1',
            operatorId: 'op-1',
            isEdcConnected: true,
          ),
        );
    addTearDown(() async {
      await bloc.close();
      await conn.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: BlocProvider<CheckoutStagingBloc>.value(
          value: bloc,
          child: const Scaffold(body: Center(child: SplitTenderOrchestratorModal())),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
    bloc
      ..add(const CheckoutStagingTenderLegAdded(TenderType.cash, amountMinor: 50000))
      ..add(const CheckoutStagingTenderLegAdded(TenderType.edcCard, amountMinor: 61000));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('split-lock-and-pay-btn')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('split-save-failed-banner')), findsOneWidget);
    expect(find.textContaining('was not charged'), findsOneWidget);
    expect(find.textContaining('disk full'), findsNothing);
  });
}
