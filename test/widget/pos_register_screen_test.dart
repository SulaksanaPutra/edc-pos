import 'dart:async';

import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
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
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/screens/pos_register_screen.dart';
import 'package:aegistill_mpos/ports/held_order_repository_port.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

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
  Future<void> dispose() => _ctrl.close();
}

final class _FakeWal implements WalRepositoryPort {
  @override
  Future<List<CatalogItem>> getActiveCatalogItems() async => const <CatalogItem>[
    CatalogItem(
      id: 'c1',
      sku: 'BEV-001',
      name: 'Single Origin Espresso',
      category: CatalogCategory.bev,
      unitPriceMinor: 35000,
      stockCount: 10,
    ),
    CatalogItem(
      id: 'c2',
      sku: 'PST-001',
      name: 'Butter Croissant',
      category: CatalogCategory.pst,
      unitPriceMinor: 45000,
      stockCount: 5,
    ),
  ];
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
  Future<List<Operator>> getActiveOperators() async => const <Operator>[];
  @override
  Future<ShiftSession?> getActiveShift() async => null;
  @override
  Future<List<Order>> getHeldOrders(String shiftId) async => const <Order>[];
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
        theme: AegisTheme.light,
        home: BlocProvider<CatalogBloc>.value(
          value: catalogBloc,
          child: BlocProvider<CartBloc>.value(
            value: cartBloc,
            child: PosRegisterScreen(
              storeName: 'Aegis Coffee',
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

    final headerPills = tester.widgetList<AegisStatusPill>(find.byType(AegisStatusPill)).toList();
    expect(headerPills, hasLength(3));
    for (final pill in headerPills) {
      expect(pill.showDot, isFalse);
      expect(pill.tone, AegisStatusTone.neutral);
      expect(pill.isLive, isTrue);
    }

    expect(find.text('Single Origin Espresso'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('pos-product-tile-BEV-001')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pumpAndSettle();
    expect(cartBloc.state.totalQuantity, 1);

    // Search non-matching query -> empty state + Clear Search
    await tester.enterText(find.byType(TextField), 'NO_SUCH_SKU');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pumpAndSettle();
    expect(find.text('No matching items found'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('pos-clear-search-btn')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pumpAndSettle();
    expect(find.text('Butter Croissant'), findsOneWidget);

    // Toggle Keypad mode
    await tester.tap(find.text('Keypad'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('pos-keypad-slot')), findsOneWidget);

    final semantics = tester.ensureSemantics();
    try {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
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
        theme: AegisTheme.light,
        home: BlocProvider<CatalogBloc>.value(
          value: catalogBloc,
          child: BlocProvider<CartBloc>.value(
            value: cartBloc,
            child: PosRegisterScreen(
              storeName: 'Aegis Coffee',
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
