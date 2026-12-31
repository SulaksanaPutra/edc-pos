import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/coupon_scan_session.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/coupon_discount_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/widgets/cart_panel.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/held_order_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

final class _FakeCouponPort implements CouponPort {
  @override
  Future<Result<AppliedCoupon>> validateCoupon({
    required String code,
    required Money subtotalMinor,
  }) async {
    if (code.trim().toUpperCase() == 'MEMBER10') {
      return const Ok<AppliedCoupon>(
        AppliedCoupon(
          minSubtotalMinor: zeroIdr,
          code: 'MEMBER10',
          label: 'Member 10% off',
          discountType: CouponDiscountType.percentage,
          discountValue: 1000,
        ),
      );
    }
    return const Err<AppliedCoupon>(ResultError(message: 'Coupon code not found.'));
  }

  @override
  Future<List<AppliedCoupon>> getActiveCoupons() async => const <AppliedCoupon>[];

  @override
  Future<CouponScanSession> createCouponSession({required String terminalId}) async =>
      CouponScanSession(
        sessionId: 'CPN-0001-TEST01',
        terminalId: terminalId,
        qrPayload: 'COUPON:CPN-0001-TEST01:$terminalId:1735000000000:NONCE:SIG',
        issuedAtServerMs: 1735000000000,
        expiresAtServerMs: 1735000060000,
      );

  @override
  Stream<String> watchCouponSession({required String sessionId}) => const Stream<String>.empty();

  @override
  Future<void> dispose() async {}
}

final class _FakeDualClock implements DualClock {
  @override
  int get monotonicMs => 1000;

  @override
  int get serverSyncedMs => 1735000000000;

  @override
  int get clockDriftMs => 0;

  @override
  void syncServerTime(int serverEpochMs) {}
}

final class _InMemoryHeldOrderRepo implements HeldOrderRepositoryPort {
  final StreamController<int> _countController = StreamController<int>.broadcast();
  final Map<String, HeldOrderSnapshot> _store = <String, HeldOrderSnapshot>{};

  @override
  Future<void> parkHeldOrder({required Order order, required List<OrderLineItem> lineItems}) async {
    _store[order.id] = HeldOrderSnapshot(order: order, lineItems: lineItems);
    _countController.add(_store.length);
  }

  @override
  Future<List<Order>> getHeldOrders(String shiftId) async {
    return _store.values.map((s) => s.order).toList(growable: false);
  }

  @override
  Future<int> getHeldOrdersCount(String shiftId) async => _store.length;

  @override
  Stream<int> watchHeldOrdersCount(String shiftId) => _countController.stream;

  @override
  Future<List<OrderLineItem>> getLineItemsForOrder(String orderId) async {
    return _store[orderId]?.lineItems ?? const <OrderLineItem>[];
  }

  @override
  Future<HeldOrderSnapshot?> resumeHeldOrder({
    required String heldOrderId,
    required int nowServerMs,
    Order? parkCurrentOrder,
    List<OrderLineItem>? parkCurrentLineItems,
  }) async {
    final removed = _store.remove(heldOrderId);
    _countController.add(_store.length);
    return removed;
  }

  @override
  Future<bool> discardHeldOrder({required String orderId, required int nowServerMs}) async {
    final removed = _store.remove(orderId) != null;
    _countController.add(_store.length);
    return removed;
  }

  @override
  Future<void> dispose() => _countController.close();
}

const CatalogItem _espresso = CatalogItem(
  id: 'cat-1',
  sku: 'BEV-001',
  name: 'Single Origin Espresso',
  categoryId: 'cat-bev',
  categoryName: 'Beverages',
  unitPriceMinor: Money(35000, idr),
);

const CatalogItem _croissant = CatalogItem(
  id: 'cat-2',
  sku: 'PST-001',
  name: 'Butter Croissant',
  categoryId: 'cat-pst',
  categoryName: 'Pastries',
  unitPriceMinor: Money(45000, idr),
);

void main() {
  group('ProductTile', () {
    testWidgets('enforces minHeight >= 132dp and triggers onTap', (tester) async {
      CatalogItem? tapped;
      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: Scaffold(
            body: SizedBox(
              width: 220,
              child: ProductTile(item: _espresso, onTap: (item) => tapped = item),
            ),
          ),
        ),
      );

      final tileSize = tester.getSize(find.byType(ProductTile));
      expect(tileSize.height, greaterThanOrEqualTo(132));
      expect(find.text('Beverages'), findsOneWidget);
      expect(find.text('BEV'), findsNothing);
      expect(find.text('Single Origin Espresso'), findsOneWidget);
      expect(find.text('Rp 35.000'), findsOneWidget);

      await tester.tap(find.byType(ProductTile));
      await tester.pump();
      expect(tapped, equals(_espresso));
    });
  });

  group('CartPanel', () {
    late _InMemoryHeldOrderRepo repo;
    late CartBloc cartBloc;

    setUp(() {
      repo = _InMemoryHeldOrderRepo();
      cartBloc = CartBloc(
        settings: idrStoreMoney,
        heldOrderDao: repo,
        clock: _FakeDualClock(),
        couponPort: _FakeCouponPort(),
        shiftId: 'shift-1',
        operatorId: 'op-1',
      );
    });

    tearDown(() async {
      await cartBloc.close();
      await repo.dispose();
    });

    Future<void> flushBloc(WidgetTester tester) async {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
    }

    Future<void> pumpCartPanel(
      WidgetTester tester, {
      required Size viewport,
      required VoidCallback onHoldOrder,
      required VoidCallback onSplitPayment,
      required VoidCallback onCharge,
      AccessMode accessMode = AccessMode.cashierAdmin,
      VoidCallback? onOpenHeldOrders,
      VoidCallback? onTaxInfoPressed,
    }) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: BlocProvider<CartBloc>.value(
            value: cartBloc,
            child: Scaffold(
              body: Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: viewport.width >= 900 ? 440 : viewport.width,
                  height: viewport.width >= 900 ? viewport.height : viewport.height * 0.9,
                  child: CartPanel(
                    accessMode: accessMode,
                    orderNumber: '#20261201042',
                    onOpenHeldOrders: onOpenHeldOrders,
                    onTaxInfoPressed: onTaxInfoPressed,
                    onHoldOrder: onHoldOrder,
                    onSplitPayment: onSplitPayment,
                    onCharge: onCharge,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await flushBloc(tester);
    }

    testWidgets(
      'empty cart disables Hold Order, Split Payment, Charge, and Clear Cart at 1180x820',
      (tester) async {
        var holdCalls = 0;
        var splitCalls = 0;
        var chargeCalls = 0;
        var taxInfoCalls = 0;
        var heldCalls = 0;

        await pumpCartPanel(
          tester,
          viewport: const Size(1180, 820),
          onHoldOrder: () => holdCalls++,
          onSplitPayment: () => splitCalls++,
          onCharge: () => chargeCalls++,
          onTaxInfoPressed: () => taxInfoCalls++,
          onOpenHeldOrders: () => heldCalls++,
        );

        expect(find.text('Current Order'), findsOneWidget);
        expect(find.text('#20261201042'), findsOneWidget);
        expect(find.text('No items in cart'), findsOneWidget);
        expect(find.text('Held (0)'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('cart-hold-order-btn')));
        await tester.tap(find.byKey(const ValueKey<String>('cart-split-payment-btn')));
        await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
        await tester.pump();
        expect(holdCalls, 0);
        expect(splitCalls, 0);
        expect(chargeCalls, 0);

        await tester.tap(find.byKey(const ValueKey<String>('cart-tax-info-trigger')));
        await tester.tap(find.byKey(const ValueKey<String>('cart-held-badge-trigger')));
        await tester.pump();
        expect(taxInfoCalls, 1);
        expect(heldCalls, 1);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'supports line-item stepper increment/decrement-to-remove, coupon redeem/remove, and Clear Cart',
      (tester) async {
        var holdCalls = 0;
        var splitCalls = 0;
        var chargeCalls = 0;

        cartBloc.add(const CartItemAdded(_espresso));
        await pumpCartPanel(
          tester,
          viewport: const Size(1180, 820),
          onHoldOrder: () => holdCalls++,
          onSplitPayment: () => splitCalls++,
          onCharge: () => chargeCalls++,
        );

        expect(find.text('Single Origin Espresso'), findsOneWidget);
        expect(find.text('Rp 38.850'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey<String>('qty-stepper-increment')),
            matching: find.byType(InkWell),
          ),
        );
        await flushBloc(tester);
        expect(cartBloc.state.items.single.quantity, 2);
        final renderedTexts = tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data)
            .toList();
        expect(find.text('2'), findsOneWidget, reason: 'Rendered texts: $renderedTexts');
        expect(find.text('Rp 77.700'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('cart-coupon-open-modal-btn')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const ValueKey<String>('cart-coupon-input')), 'member10');
        await tester.tap(find.byKey(const ValueKey<String>('cart-coupon-apply-btn')));
        await flushBloc(tester);
        await tester.pumpAndSettle();
        expect(find.text('Coupon (MEMBER10)'), findsOneWidget);
        expect(find.text('Rp 69.930'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('cart-coupon-remove-btn')));
        await flushBloc(tester);
        expect(find.text('Coupon (MEMBER10)'), findsNothing);
        expect(find.text('Rp 77.700'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('cart-hold-order-btn')));
        await tester.tap(find.byKey(const ValueKey<String>('cart-split-payment-btn')));
        await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
        await tester.pump();
        expect(holdCalls, 1);
        expect(splitCalls, 1);
        expect(chargeCalls, 1);

        await tester.tap(find.byKey(const ValueKey<String>('qty-stepper-decrement')));
        await flushBloc(tester);
        expect(find.text('1'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey<String>('qty-stepper-decrement')));
        await flushBloc(tester);
        expect(find.text('No items in cart'), findsOneWidget);

        cartBloc.add(const CartItemAdded(_croissant));
        await flushBloc(tester);
        expect(find.text('Butter Croissant'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey<String>('cart-clear-btn')));
        await flushBloc(tester);
        expect(find.text('No items in cart'), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly at 390x844 (90% bottom sheet) with passing AccessibilityGuidelines',
      (tester) async {
        cartBloc.add(const CartItemAdded(_espresso));
        await pumpCartPanel(
          tester,
          viewport: const Size(390, 844),
          onHoldOrder: () {},
          onSplitPayment: () {},
          onCharge: () {},
          onTaxInfoPressed: () {},
          onOpenHeldOrders: () {},
        );

        expect(find.text('Single Origin Espresso'), findsOneWidget);
        expect(find.text('Rp 38.850'), findsOneWidget);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'keeps identical footer vertical spacing and item remove button across staff and self-checkout modes',
      (tester) async {
        cartBloc.add(const CartItemAdded(_espresso));

        Future<({double subtotalToCoupon, double couponToTax, double taxToTotal})>
        measureFooterGaps(AccessMode mode) async {
          await pumpCartPanel(
            tester,
            viewport: const Size(1180, 820),
            accessMode: mode,
            onHoldOrder: () {},
            onSplitPayment: () {},
            onCharge: () {},
            onTaxInfoPressed: () {},
            onOpenHeldOrders: () {},
          );

          final lineId = cartBloc.state.items.single.id;
          expect(find.byKey(ValueKey<String>('cart-remove-item-$lineId')), findsOneWidget);

          final subtotalRect = tester.getRect(find.text('Subtotal'));
          final couponRect = tester.getRect(find.text('Coupon'));
          final taxRect = tester.getRect(find.text('PPN 11%'));
          final totalRect = tester.getRect(find.text('Total'));

          return (
            subtotalToCoupon: couponRect.top - subtotalRect.bottom,
            couponToTax: taxRect.top - couponRect.bottom,
            taxToTotal: totalRect.top - taxRect.bottom,
          );
        }

        final staffGaps = await measureFooterGaps(AccessMode.cashierAdmin);
        final selfCheckoutGaps = await measureFooterGaps(AccessMode.selfCheckout);

        expect(staffGaps.subtotalToCoupon, closeTo(selfCheckoutGaps.subtotalToCoupon, 0.5));
        expect(staffGaps.couponToTax, closeTo(selfCheckoutGaps.couponToTax, 0.5));
        expect(staffGaps.taxToTotal, closeTo(selfCheckoutGaps.taxToTotal, 0.5));

        final lineId = cartBloc.state.items.single.id;
        await pumpCartPanel(
          tester,
          viewport: const Size(1180, 820),
          onHoldOrder: () {},
          onSplitPayment: () {},
          onCharge: () {},
        );
        await tester.tap(find.byKey(ValueKey<String>('cart-remove-item-$lineId')));
        await flushBloc(tester);
        expect(cartBloc.state.items, isEmpty);
      },
    );
  });
}
