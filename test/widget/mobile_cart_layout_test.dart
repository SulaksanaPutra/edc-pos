import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/catalog_bloc.dart';
import 'package:pos/features/register/presentation/bloc/catalog_event.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/cart_panel.dart';
import 'package:pos/ports/held_order_repository_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';

final class _NoHeldOrders extends Fake implements HeldOrderRepositoryPort {}

final class _EmptyCatalog extends Fake implements WalRepositoryPort {
  @override
  Future<List<CatalogItem>> getActiveCatalogItems() async => const <CatalogItem>[];

  @override
  Future<List<CatalogItemCategory>> getActiveCatalogCategories() async =>
      const <CatalogItemCategory>[];
}

void main() {
  Future<CartBloc> openRegister(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cart = CartBloc(
      settings: idrStoreMoney,
      heldOrderDao: _NoHeldOrders(),
      clock: FakeDualClock(),
      shiftId: 'shift-1',
      operatorId: 'op-1',
    )..add(const CartCustomItemAdded(name: 'Balayage', unitPriceMinor: 987654321));
    final catalog = CatalogBloc(walRepository: _EmptyCatalog())..add(const CatalogLoadRequested());
    addTearDown(() async {
      await cart.close();
      await catalog.close();
    });
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<CatalogBloc>.value(value: catalog),
            BlocProvider<CartBloc>.value(value: cart),
          ],
          child: RegisterScreen(
            storeName: 'Store',
            registerLabel: 'Register 01',
            cashierShortName: 'Ayu',
            onHoldOrder: () {},
            onSplitPayment: () {},
            onCharge: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cart;
  }

  testWidgets('turning a tablet to landscape closes the basket sheet and keeps the basket', (
    tester,
  ) async {
    final cart = await openRegister(tester, const Size(820, 1180));
    await tester.tap(find.byKey(const ValueKey<String>('pos-review-cart-btn')));
    await tester.pumpAndSettle();
    expect(find.byType(CartPanel), findsOneWidget);

    tester.view.physicalSize = const Size(1180, 820);
    await tester.pumpAndSettle();
    expect(find.byType(CartPanel), findsOneWidget);
    expect(find.byType(ModalBarrier).hitTestable(), findsNothing);
    expect(cart.state.totalQuantity, 1);
    expect(tester.takeException(), isNull);
  });
}
