import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/shells/barcode_and_qr_scanner_modal.dart';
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
import 'package:pos/features/register/presentation/widgets/sku_scanner_modal.dart';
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
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'supports continuous multi-SKU scan, unknown SKU banner, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
          disableAnimations: true,
        );
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final wal = _FakeWal();
        final heldRepo = _FakeHeldRepo();
        final catalogBloc = CatalogBloc(walRepository: wal)..add(const CatalogLoadRequested());
        final cartBloc = CartBloc(
          settings: idrStoreMoney,
          heldOrderDao: heldRepo,
          clock: _FakeClock(),
          shiftId: 'shift-1',
          operatorId: 'op-1',
        );
        addTearDown(() async {
          await catalogBloc.close();
          await cartBloc.close();
          await heldRepo.dispose();
        });

        var doneTapped = false;
        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<CatalogBloc>.value(value: catalogBloc),
                BlocProvider<CartBloc>.value(value: cartBloc),
              ],
              child: Scaffold(
                body: Center(
                  child: SkuScannerModal(useMockViewfinder: true, onDone: () => doneTapped = true),
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        final items = catalogBloc.state.allItems;
        expect(items.length, greaterThanOrEqualTo(2));
        final first = items[0];
        final second = items[1];

        await tester.enterText(find.byKey(const ValueKey<String>('sku-manual-input')), first.sku);
        await tester.tap(find.byKey(const ValueKey<String>('sku-manual-add-btn')));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('sku-scan-match-banner')), findsOneWidget);
        expect(find.text('${first.name} · +1 Added'), findsOneWidget);
        expect(cartBloc.state.totalQuantity, 1);

        await tester.enterText(find.byKey(const ValueKey<String>('sku-manual-input')), second.sku);
        await tester.tap(find.byKey(const ValueKey<String>('sku-manual-add-btn')));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        expect(find.text('${second.name} · +1 Added'), findsOneWidget);
        expect(cartBloc.state.totalQuantity, 2);

        await tester.enterText(
          find.byKey(const ValueKey<String>('sku-manual-input')),
          'UNKNOWN-999',
        );
        await tester.tap(find.byKey(const ValueKey<String>('sku-manual-add-btn')));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('sku-scan-unknown-banner')), findsOneWidget);
        expect(cartBloc.state.totalQuantity, 2);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }

        await tester.tap(find.byKey(const ValueKey<String>('sku-done-scanning-btn')));
        await tester.pumpAndSettle();
        expect(doneTapped, isTrue);
      },
    );
  }

  testWidgets('MobileScanner errorBuilder reuses ScannerErrorFallback and hides raw errors', (
    tester,
  ) async {
    final wal = _FakeWal();
    final heldRepo = _FakeHeldRepo();
    final catalogBloc = CatalogBloc(walRepository: wal)..add(const CatalogLoadRequested());
    final cartBloc = CartBloc(
      settings: idrStoreMoney,
      heldOrderDao: heldRepo,
      clock: _FakeClock(),
      shiftId: 'shift-1',
      operatorId: 'op-1',
    );
    addTearDown(() async {
      await catalogBloc.close();
      await cartBloc.close();
      await heldRepo.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<CatalogBloc>.value(value: catalogBloc),
            BlocProvider<CartBloc>.value(value: cartBloc),
          ],
          child: const Scaffold(body: Center(child: SkuScannerModal())),
        ),
      ),
    );
    await tester.pump();

    final scanner = tester.widget<MobileScanner>(
      find.byKey(const ValueKey<String>('sku-live-mobile-scanner')),
    );
    expect(scanner.errorBuilder, isNotNull);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => scanner.errorBuilder!(
              context,
              const MobileScannerException(
                errorCode: MobileScannerErrorCode.genericError,
                errorDetails: MobileScannerErrorDetails(
                  message: 'The start method did not return a view configuration.',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ScannerErrorFallback), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('sku-scanner-error-fallback')), findsOneWidget);
    expect(find.text('Camera Unavailable'), findsOneWidget);
    expect(find.text('Enter SKU manually below.'), findsOneWidget);
    expect(find.textContaining('view configuration'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => scanner.errorBuilder!(
              context,
              const MobileScannerException(errorCode: MobileScannerErrorCode.permissionDenied),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Camera Permission Needed'), findsOneWidget);
    expect(find.text('Allow camera access in settings. Enter SKU manually below.'), findsOneWidget);
  });
}
