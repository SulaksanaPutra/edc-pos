import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/widgets/hold_order_modal.dart';
import 'package:pos/ports/held_order_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';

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
  }) async => _store.remove(heldOrderId);

  @override
  Future<bool> discardHeldOrder({required String orderId, required int nowServerMs}) async =>
      _store.remove(orderId) != null;

  @override
  Future<void> dispose() => _ctrl.close();
}

const CatalogItem _kopi = CatalogItem(
  id: 'c1',
  sku: 'BEV-001',
  name: 'Kopi Susu Gula Aren',
  categoryId: 'cat-bev',
  categoryName: 'Beverages',
  unitPriceMinor: Money(28000, idr),
);

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'shows order details and parks order with its sequence ID and note at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = _InMemoryHeldRepo();
        final cartBloc = CartBloc(
          settings: idrStoreMoney,
          heldOrderDao: repo,
          clock: _FakeClock(),
          shiftId: 'shift-1',
          operatorId: 'op-1',
        )..add(const CartItemAdded(_kopi));
        addTearDown(() async {
          await cartBloc.close();
          await repo.dispose();
        });

        var confirmed = false;
        var closed = false;

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: BlocProvider<CartBloc>.value(
              value: cartBloc,
              child: Scaffold(
                body: HoldOrderModal(
                  orderNumber: '20261201042',
                  onConfirmed: () => confirmed = true,
                  onClose: () => closed = true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('20261201042'), findsOneWidget);
        expect(find.text('1 item'), findsOneWidget);
        expect(find.text('Kopi Susu Gula Aren'), findsOneWidget);
        expect(find.text('1×'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey<String>('hold-order-note-field')),
          'Waiting for friend',
        );
        await tester.tap(find.byKey(const ValueKey<String>('hold-order-confirm-btn')));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        expect(confirmed, isTrue);
        expect(closed, isTrue);
        expect(cartBloc.state.items, isEmpty);
        expect(cartBloc.state.heldOrdersCount, 1);
        final held = cartBloc.state.heldOrders.single;
        expect(held.receiptNumber, '20261201042');
        expect(held.note, 'Waiting for friend');
        expect(cartBloc.state.heldOrderItems[held.id], hasLength(1));
      },
    );
  }
}
