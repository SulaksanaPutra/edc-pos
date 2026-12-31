import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_slide_over_drawer.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/widgets/held_orders_drawer.dart';
import 'package:pos/ports/held_order_repository_port.dart';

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

  @override
  Future<void> dispose() => _ctrl.close();
}

const CatalogItem _latte = CatalogItem(
  id: 'c1',
  sku: 'BEV-002',
  name: 'Oat Latte',
  categoryId: 'cat-bev',
  categoryName: 'Beverages',
  unitPriceMinor: Money(42000, idr),
);

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'displays held order products and sequence ID without Hold Current Order or register footer at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = _InMemoryHeldRepo();
        final cartBloc =
            CartBloc(
                settings: idrStoreMoney,
                heldOrderDao: repo,
                clock: _FakeClock(),
                shiftId: 'shift-1',
                operatorId: 'op-1',
              )
              ..add(const CartItemAdded(_latte))
              ..add(const CartItemAdded(_latte))
              ..add(const CartOrderParked(note: 'Table 7', orderNumber: '20261201099'));
        addTearDown(() async {
          await cartBloc.close();
          await repo.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: BlocProvider<CartBloc>.value(
              value: cartBloc,
              child: const Scaffold(body: HeldOrdersDrawer()),
            ),
          ),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        final drawer = tester.widget<PosSlideOverDrawer>(find.byType(PosSlideOverDrawer));
        expect(drawer.footer, isNull);
        expect(find.text('Hold Current Order'), findsNothing);
        expect(find.textContaining('Active Register:'), findsNothing);
        expect(find.text('Held Orders (1)'), findsOneWidget);
        expect(find.text('Table 7'), findsOneWidget);
        expect(find.text('20261201099'), findsOneWidget);
        expect(find.text('#20261201099'), findsNothing);
        expect(find.text('Oat Latte'), findsOneWidget);
        expect(find.text('2×'), findsOneWidget);

        final heldId = cartBloc.state.heldOrders.single.id;

        await tester.tap(find.byKey(ValueKey<String>('held-order-discard-$heldId')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey<String>('held-order-confirm-discard-$heldId')));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();
        expect(cartBloc.state.heldOrdersCount, 0);
        expect(find.text('Held Orders'), findsOneWidget);
        expect(find.text('No held orders'), findsOneWidget);
        expect(
          tester.widget<PosSlideOverDrawer>(find.byType(PosSlideOverDrawer)).fillViewport,
          isTrue,
        );

        final drawerBodyRect = tester.getRect(find.byType(SingleChildScrollView).first);
        final emptyTitleRect = tester.getRect(find.text('No held orders'));
        expect((emptyTitleRect.center.dy - drawerBodyRect.center.dy).abs(), lessThan(48));

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'HeldOrdersDrawer.show slides in from the right at ${viewport.width.toInt()}x${viewport.height.toInt()}',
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
        );
        addTearDown(() async {
          await cartBloc.close();
          await repo.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () => HeldOrdersDrawer.show(context: context, cartBloc: cartBloc),
                    child: const Text('Open Held Orders'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Held Orders'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final slide = tester.widget<SlideTransition>(
          find
              .ancestor(of: find.byType(HeldOrdersDrawer), matching: find.byType(SlideTransition))
              .first,
        );
        expect(slide.position.value.dx, greaterThan(0));
        await tester.pumpAndSettle();
        expect(find.text('No held orders'), findsOneWidget);
      },
    );

    testWidgets(
      'HeldOrdersDrawer smoothly animates card out on Resume Order at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var closeCount = 0;
        final repo = _InMemoryHeldRepo();
        final cartBloc =
            CartBloc(
                settings: idrStoreMoney,
                heldOrderDao: repo,
                clock: _FakeClock(),
                shiftId: 'shift-1',
                operatorId: 'op-1',
              )
              ..add(const CartItemAdded(_latte))
              ..add(const CartOrderParked(note: 'Table 3', orderNumber: '20261201100'));
        addTearDown(() async {
          await cartBloc.close();
          await repo.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: BlocProvider<CartBloc>.value(
              value: cartBloc,
              child: Scaffold(body: HeldOrdersDrawer(onClose: () => closeCount += 1)),
            ),
          ),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        final heldId = cartBloc.state.heldOrders.single.id;
        final itemFinder = find.byKey(ValueKey<String>('held-order-item-$heldId'));
        final initialHeight = tester.getSize(itemFinder).height;

        await tester.tap(find.byKey(ValueKey<String>('held-order-resume-$heldId')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 75));

        expect(itemFinder, findsOneWidget);
        expect(tester.getSize(itemFinder).height, lessThan(initialHeight));
        final animatedOpacity = tester.widget<AnimatedOpacity>(
          find.descendant(of: itemFinder, matching: find.byType(AnimatedOpacity)),
        );
        expect(animatedOpacity.opacity, 0);

        await tester.pumpAndSettle();
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        expect(cartBloc.state.heldOrdersCount, 0);
        expect(cartBloc.state.items.length, 1);
        expect(closeCount, 1);
      },
    );
  }
}
