import 'dart:async';

import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/aegis_cart_panel.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/aegis_product_tile.dart';
import 'package:aegistill_mpos/ports/held_order_repository_port.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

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

  Future<void> dispose() => _countController.close();
}

const CatalogItem _espresso = CatalogItem(
  id: 'cat-1',
  sku: 'BEV-001',
  name: 'Single Origin Espresso',
  category: CatalogCategory.bev,
  unitPriceMinor: 35000,
  stockCount: 14,
);

const CatalogItem _croissant = CatalogItem(
  id: 'cat-2',
  sku: 'PST-001',
  name: 'Butter Croissant',
  category: CatalogCategory.pst,
  unitPriceMinor: 45000,
  stockCount: 0,
);

void main() {
  group('AegisProductTile', () {
    testWidgets(
      'enforces minHeight >= 132dp, omits stock badge when disabled, and triggers onTap',
      (tester) async {
        CatalogItem? tapped;
        await tester.pumpWidget(
          MaterialApp(
            theme: AegisTheme.light,
            home: Scaffold(
              body: SizedBox(
                width: 220,
                child: AegisProductTile(item: _espresso, onTap: (item) => tapped = item),
              ),
            ),
          ),
        );

        final tileSize = tester.getSize(find.byType(AegisProductTile));
        expect(tileSize.height, greaterThanOrEqualTo(132));
        expect(find.text('BEV'), findsOneWidget);
        expect(find.text('Single Origin Espresso'), findsOneWidget);
        expect(find.text('Rp 35.000'), findsOneWidget);
        expect(find.textContaining('left'), findsNothing);

        await tester.tap(find.byType(AegisProductTile));
        await tester.pump();
        expect(tapped, equals(_espresso));
      },
    );

    testWidgets('shows stock badge only when inventoryTrackingEnabled is true', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AegisTheme.light,
          home: Scaffold(
            body: SizedBox(
              width: 220,
              child: AegisProductTile(
                item: _croissant,
                inventoryTrackingEnabled: true,
                onTap: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('0 left'), findsOneWidget);
      expect(find.text('PST'), findsOneWidget);
      expect(find.text('Rp 45.000'), findsOneWidget);
    });
  });

  group('AegisCartPanel', () {
    late _InMemoryHeldOrderRepo repo;
    late CartBloc cartBloc;

    setUp(() {
      repo = _InMemoryHeldOrderRepo();
      cartBloc = CartBloc(
        heldOrderDao: repo,
        clock: _FakeDualClock(),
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
      await tester.pumpAndSettle();
      await tester.pump();
    }

    Future<void> pumpCartPanel(
      WidgetTester tester, {
      required Size viewport,
      required VoidCallback onHoldOrder,
      required VoidCallback onSplitPayment,
      required VoidCallback onCharge,
      VoidCallback? onOpenHeldOrders,
      VoidCallback? onTaxInfoPressed,
    }) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AegisTheme.light,
          home: BlocProvider<CartBloc>.value(
            value: cartBloc,
            child: Scaffold(
              body: Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: viewport.width >= 900 ? 440 : viewport.width,
                  height: viewport.width >= 900 ? viewport.height : viewport.height * 0.9,
                  child: AegisCartPanel(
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
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'supports line-item stepper increment/decrement-to-remove, Member 10% toggle, and Clear Cart',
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

        // 35,000 + 11% PPN (3,850) = 38,850
        expect(find.text('Single Origin Espresso'), findsOneWidget);
        expect(find.text('Rp 38.850'), findsOneWidget);

        // Increment quantity to 2 -> subtotal 70,000, PPN 7,700, total 77,700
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

        // Toggle Member 10% -> discount 7,000, net 63,000, PPN 6,930, total 69,930
        await tester.tap(find.byKey(const ValueKey<String>('cart-discount-member')));
        await flushBloc(tester);
        expect(find.text('Discount (10%)'), findsOneWidget);
        expect(find.text('Rp 69.930'), findsOneWidget);

        // CTAs are enabled when non-empty
        await tester.tap(find.byKey(const ValueKey<String>('cart-hold-order-btn')));
        await tester.tap(find.byKey(const ValueKey<String>('cart-split-payment-btn')));
        await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
        await tester.pump();
        expect(holdCalls, 1);
        expect(splitCalls, 1);
        expect(chargeCalls, 1);

        // Decrement twice: 2 -> 1 -> removed cleanly
        await tester.tap(find.byKey(const ValueKey<String>('qty-stepper-decrement')));
        await flushBloc(tester);
        expect(find.text('1'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey<String>('qty-stepper-decrement')));
        await flushBloc(tester);
        expect(find.text('No items in cart'), findsOneWidget);

        // Re-add and verify Clear Cart resets cart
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
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  });
}
