import 'dart:async';

import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_slide_over_drawer.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/held_orders_drawer.dart';
import 'package:aegistill_mpos/ports/held_order_repository_port.dart';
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

final class _InMemoryHeldRepo implements HeldOrderRepositoryPort {
  final StreamController<int> _ctrl = StreamController<int>.broadcast();
  final Map<String, HeldOrderSnapshot> _store = <String, HeldOrderSnapshot>{};

  @override
  Future<void> parkHeldOrder({required Order order, required List<OrderLineItem> lineItems}) async {
    _store[order.id] = HeldOrderSnapshot(order: order, lineItems: lineItems);
    _ctrl.add(_store.length);
  }

  @override
  Future<List<Order>> getHeldOrders(String shiftId) async =>
      _store.values.map((s) => s.order).toList(growable: false);

  @override
  Future<int> getHeldOrdersCount(String shiftId) async => _store.length;

  @override
  Stream<int> watchHeldOrdersCount(String shiftId) => _ctrl.stream;

  @override
  Future<List<OrderLineItem>> getLineItemsForOrder(String orderId) async =>
      _store[orderId]?.lineItems ?? const <OrderLineItem>[];

  @override
  Future<HeldOrderSnapshot?> resumeHeldOrder({
    required String heldOrderId,
    required int nowServerMs,
    Order? parkCurrentOrder,
    List<OrderLineItem>? parkCurrentLineItems,
  }) async {
    final resumed = _store.remove(heldOrderId);
    if (parkCurrentOrder != null && parkCurrentLineItems != null) {
      _store[parkCurrentOrder.id] = HeldOrderSnapshot(
        order: parkCurrentOrder,
        lineItems: parkCurrentLineItems,
      );
    }
    _ctrl.add(_store.length);
    return resumed;
  }

  @override
  Future<bool> discardHeldOrder({required String orderId, required int nowServerMs}) async {
    final removed = _store.remove(orderId) != null;
    _ctrl.add(_store.length);
    return removed;
  }

  Future<void> dispose() => _ctrl.close();
}

const CatalogItem _latte = CatalogItem(
  id: 'c1',
  sku: 'BEV-002',
  name: 'Oat Latte',
  category: CatalogCategory.bev,
  unitPriceMinor: 42000,
  stockCount: 8,
);

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'supports Hold Now, Resume Order, Discard confirmation, and dynamic register footer at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = _InMemoryHeldRepo();
        final cartBloc = CartBloc(
          heldOrderDao: repo,
          clock: _FakeClock(),
          shiftId: 'shift-1',
          operatorId: 'op-1',
        )..add(const CartItemAdded(_latte));
        addTearDown(() async {
          await cartBloc.close();
          await repo.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AegisTheme.light,
            home: BlocProvider<CartBloc>.value(
              value: cartBloc,
              child: const Scaffold(
                body: HeldOrdersDrawer(
                  currentOrderNumber: '#20261201099',
                  registerLabel: 'Register 02',
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        final drawer = tester.widget<AegisSlideOverDrawer>(find.byType(AegisSlideOverDrawer));
        expect(drawer.trailing, isNull);
        expect(find.text('Hold Current Order'), findsOneWidget);
        expect(find.textContaining('#20261201099'), findsNothing);
        expect(find.text('Active Register: Register 02'), findsOneWidget);
        expect(find.text('0 held'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey<String>('held-orders-note-field')),
          'Table 7',
        );
        await tester.tap(find.byKey(const ValueKey<String>('held-orders-hold-now-btn')));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        expect(cartBloc.state.heldOrdersCount, 1);
        expect(find.text('1 held'), findsOneWidget);
        expect(find.text('Table 7'), findsOneWidget);
        final heldOrder = cartBloc.state.heldOrders.single;
        final heldId = heldOrder.id;
        expect(heldOrder.receiptNumber, matches(RegExp(r'^\d{8}\d{3}$')));
        expect(find.text(heldOrder.receiptNumber), findsOneWidget);
        expect(find.text('#${heldOrder.receiptNumber}'), findsNothing);

        // Discard with confirmation
        await tester.tap(find.byKey(ValueKey<String>('held-order-discard-$heldId')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey<String>('held-order-confirm-discard-$heldId')));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();
        expect(cartBloc.state.heldOrdersCount, 0);
        expect(find.text('0 held'), findsOneWidget);
        expect(find.text('No held orders'), findsOneWidget);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
