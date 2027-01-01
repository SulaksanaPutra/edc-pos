import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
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
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/catalog_bloc.dart';
import 'package:pos/features/register/presentation/bloc/catalog_event.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/ports/held_order_repository_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

final class _FakeClock implements DualClock {
  @override
  int get monotonicMs => 1000;
  @override
  int get serverSyncedMs => 1735000000000;
  @override
  int get clockDriftMs => 0;
  @override
  void syncServerTime(int serverEpochMs) {}
}

final class _FakeHeldRepo implements HeldOrderRepositoryPort {
  final StreamController<int> _ctrl = StreamController<int>.broadcast();
  @override
  Future<bool> discardHeldOrder({required String orderId, required int nowServerMs}) async => false;
  @override
  Future<List<Order>> getHeldOrders(String shiftId) async => const <Order>[];
  @override
  Future<int> getHeldOrdersCount(String shiftId) async => 0;
  @override
  Future<List<OrderLineItem>> getLineItemsForOrder(String orderId) async => const <OrderLineItem>[];
  @override
  Future<void> parkHeldOrder({
    required Order order,
    required List<OrderLineItem> lineItems,
  }) async {}
  @override
  Future<HeldOrderSnapshot?> resumeHeldOrder({
    required String heldOrderId,
    required int nowServerMs,
    Order? parkCurrentOrder,
    List<OrderLineItem>? parkCurrentLineItems,
  }) async => null;
  @override
  Stream<int> watchHeldOrdersCount(String shiftId) => _ctrl.stream;
  @override
  Future<void> dispose() => _ctrl.close();
}

final class _FakeWal implements WalRepositoryPort {
  @override
  Future<List<CatalogItemCategory>> getActiveCatalogCategories() async =>
      const <CatalogItemCategory>[];

  @override
  Future<List<CatalogItem>> getActiveCatalogItems() async => const <CatalogItem>[
    CatalogItem(
      id: 'c1',
      sku: 'BEV-001',
      name: 'Single Origin Espresso',
      categoryId: 'cat-bev',
      categoryName: 'Beverages',
      unitPriceMinor: Money(35000, idr),
    ),
    CatalogItem(
      id: 'c2',
      sku: 'PST-001',
      name: 'Butter Croissant',
      categoryId: 'cat-pst',
      categoryName: 'Pastries',
      unitPriceMinor: Money(45000, idr),
    ),
  ];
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
  testWidgets('1180x820 desktop split supports tile tap, search, Clear Search, and Keypad toggle', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final heldRepo = _FakeHeldRepo();
    final cartBloc = CartBloc(
      settings: idrStoreMoney,
      heldOrderDao: heldRepo,
      clock: _FakeClock(),
      shiftId: 'shift-1',
      operatorId: 'op-1',
    );
    final catalogBloc = CatalogBloc(walRepository: _FakeWal())..add(const CatalogLoadRequested());
    addTearDown(() async {
      await cartBloc.close();
      await catalogBloc.close();
      await heldRepo.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: BlocProvider<CatalogBloc>.value(
          value: catalogBloc,
          child: BlocProvider<CartBloc>.value(
            value: cartBloc,
            child: RegisterScreen(
              storeName: 'POS Coffee',
              registerLabel: 'Reg 01',
              cashierShortName: 'Ayu',
              onHoldOrder: () {},
              onSplitPayment: () {},
              onCharge: () {},
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();

    final headerPills = tester.widgetList<PosStatusPill>(find.byType(PosStatusPill)).toList();
    expect(headerPills, isEmpty);

    expect(find.text('Single Origin Espresso'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('pos-product-tile-BEV-001')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pumpAndSettle();
    expect(cartBloc.state.totalQuantity, 1);

    await tester.enterText(find.byType(TextField), 'NO_SUCH_SKU');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pumpAndSettle();
    expect(find.text('No matching items found'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('pos-clear-search-btn')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pumpAndSettle();
    expect(find.text('Butter Croissant'), findsOneWidget);

    await tester.tap(find.text('Keypad'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('pos-keypad-slot')), findsOneWidget);

    final semantics = tester.ensureSemantics();
    try {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(posTextContrastGuideline));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('390x844 handheld shows sticky Bottom Cart Dock and opens cart bottom sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final heldRepo = _FakeHeldRepo();
    final cartBloc = CartBloc(
      settings: idrStoreMoney,
      heldOrderDao: heldRepo,
      clock: _FakeClock(),
      shiftId: 'shift-1',
      operatorId: 'op-1',
    );
    final catalogBloc = CatalogBloc(walRepository: _FakeWal())..add(const CatalogLoadRequested());
    addTearDown(() async {
      await cartBloc.close();
      await catalogBloc.close();
      await heldRepo.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: BlocProvider<CatalogBloc>.value(
          value: catalogBloc,
          child: BlocProvider<CartBloc>.value(
            value: cartBloc,
            child: RegisterScreen(
              storeName: 'POS Coffee',
              registerLabel: 'Reg 01',
              cashierShortName: 'Ayu',
              onHoldOrder: () {},
              onSplitPayment: () {},
              onCharge: () {},
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('pos-bottom-cart-dock')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('pos-review-cart-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Current Order'), findsOneWidget);
  });
}
