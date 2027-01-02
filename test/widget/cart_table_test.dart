import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/ui/primitives/pos_empty_state.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/features/register/capabilities/cart_table_capability.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_bloc.dart';
import 'package:pos/features/register/presentation/widgets/cart_items_list.dart';
import 'package:pos/features/register/presentation/widgets/cart_line_row.dart';
import 'package:pos/features/register/presentation/widgets/cart_panel.dart';
import 'package:pos/features/register/presentation/widgets/cart_table_item_popover.dart';
import 'package:pos/features/register/presentation/widgets/cart_table_item_view.dart';
import 'package:pos/ports/held_order_repository_port.dart';
import 'package:pos/tenants/senja/senja_profile.dart';

import '../unit/support/cart_table_fixtures.dart';
import '../unit/support/store_money_fixtures.dart';

final class _NoHeldOrders extends Fake implements HeldOrderRepositoryPort {}

Finder _key(String value) => find.byKey(ValueKey<String>(value));

void main() {
  final scene = mockSenjaScene();
  final menu = mockSenjaMenu();
  CatalogItem dish(String sku) => menu.firstWhere((item) => item.sku == sku);

  Future<CartBloc> openCart(
    WidgetTester tester,
    List<String> skus, {
    Size size = const Size(1180, 820),
    bool isOffline = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    PosTokenResolver.activate(SenjaProfile.profile.tokens);
    addTearDown(() => PosTokenResolver.activate(PosTokenResolver.defaults));
    await cacheSenjaImages(tester, scene);
    final cart = CartBloc(
      settings: idrStoreMoney,
      heldOrderDao: _NoHeldOrders(),
      clock: FakeDualClock(),
      shiftId: 'shift-1',
      operatorId: 'op-1',
    );
    final table = CartTableBloc(tablePort: FakeCartTablePort(isOffline ? null : scene));
    addTearDown(() async {
      await cart.close();
      await table.close();
    });
    for (final sku in skus) {
      cart.add(CartItemAdded(dish(sku)));
    }
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.build(copy: SenjaProfile.profile.copy.english),
        home: BlocProvider<CartBloc>.value(
          value: cart,
          child: Scaffold(
            body: Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 450,
                child: CartPanel(
                  cartItems: CartTableCapability(table: table),
                  onHoldOrder: () {},
                  onSplitPayment: () {},
                  onCharge: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cart;
  }

  testWidgets('added dishes stand on the table with their quantity', (tester) async {
    final cart = await openCart(tester, const <String>['CKT-NEG', 'CKT-NEG', 'FD-FRI']);

    expect(_key('cart-table'), findsOneWidget);
    expect(find.byType(CartLineRow), findsNothing);
    expect(find.byType(CartTableItemView), findsNWidgets(2));
    expect(find.text('×2'), findsOneWidget);

    cart.add(CartItemAdded(dish('FD-SLI')));
    await tester.pumpAndSettle();
    expect(find.byType(CartTableItemView), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a dish changes its quantity and removes it', (tester) async {
    final cart = await openCart(tester, const <String>['CKT-NEG', 'FD-FRI']);
    final negroni = cart.state.items.first;

    await tester.tap(_key('cart-table-item-${negroni.id}'));
    await tester.pumpAndSettle();
    expect(find.byType(CartTableItemPopover), findsOneWidget);
    expect(find.text('Classic Negroni'), findsOneWidget);

    await tester.tap(_key('qty-stepper-increment'));
    await tester.pumpAndSettle();
    expect(cart.state.items.first.quantity, 2);
    expect(find.text('Rp 350.000'), findsOneWidget);

    await tester.tap(_key('cart-remove-item-${negroni.id}'));
    await tester.pumpAndSettle();
    expect(find.byType(CartTableItemPopover), findsNothing);
    expect(cart.state.items.single.sku, 'FD-FRI');
    expect(find.byType(CartTableItemView), findsOneWidget);
  });

  testWidgets('every dish on a full table can be tapped', (tester) async {
    final cart = await openCart(tester, const <String>[
      'CKT-SPR',
      'BEV-IPA',
      'FD-SLI',
      'FD-FRI',
      'BTL-CHP',
      'CKT-NEG',
    ]);
    for (final line in cart.state.items) {
      final rect = tester.getRect(_key('cart-table-item-${line.id}'));
      await tester.tapAt(Offset(rect.center.dx, rect.top + rect.height * 0.2));
      await tester.pumpAndSettle();
      expect(
        tester.widget<CartTableItemPopover>(find.byType(CartTableItemPopover)).lineId,
        line.id,
        reason: line.name,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('items after the sixth stay reachable in the full list', (tester) async {
    final cart = await openCart(tester, <String>[for (final item in menu) item.sku]);
    expect(find.byType(CartTableItemView), findsNWidgets(6));

    await tester.tap(find.text('+3 more'));
    await tester.pumpAndSettle();
    expect(find.byType(CartLineRow), findsNWidgets(menu.length));

    await tester.tap(_key('cart-remove-item-${cart.state.items.first.id}'));
    await tester.pumpAndSettle();
    expect(find.byType(CartLineRow), findsNWidgets(menu.length - 1));
  });

  testWidgets('shows the normal list when the table cannot load', (tester) async {
    await openCart(tester, const <String>['CKT-NEG'], isOffline: true);
    expect(find.byType(CartItemsList), findsOneWidget);
    expect(find.byType(CartLineRow), findsOneWidget);
  });

  testWidgets('shows the normal list on a phone', (tester) async {
    await openCart(tester, const <String>['CKT-NEG'], size: const Size(500, 844));
    expect(find.byType(CartItemsList), findsOneWidget);
  });

  testWidgets('a dish without a picture shows its name', (tester) async {
    await openCart(tester, const <String>['ENTRY']);
    expect(find.text('Entry with One Drink'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an emptied tab shows the empty message again', (tester) async {
    final cart = await openCart(tester, const <String>['CKT-NEG']);
    cart.add(const CartCleared());
    await tester.pumpAndSettle();
    expect(find.byType(PosEmptyState), findsOneWidget);
    expect(_key('cart-table'), findsNothing);
  });
}
