import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/contracts/payment_rail_capability.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/payment_method_policy.dart';
import 'package:pos/features/payment_execution/capabilities/edc_card_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/qris_rail_capability.dart';
import 'package:pos/features/payment_execution/presentation/widgets/choose_payment_method_modal.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/catalog_bloc.dart';
import 'package:pos/features/register/presentation/bloc/catalog_event.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/register_workspace_tab_item.dart';
import 'package:pos/ports/held_order_repository_port.dart';
import 'package:pos/ports/wal_repository_port.dart';
import 'package:pos/tenants/lumina/features/register/capabilities/lumina_product_card_capability.dart';
import 'package:pos/tenants/lumina/lumina_profile.dart';

import '../unit/support/store_money_fixtures.dart';

const bool _compareGoldens = bool.fromEnvironment('POS_GOLDEN_COMPARE');

final class _NoHeldOrders extends Fake implements HeldOrderRepositoryPort {}

final class _SalonCatalog extends Fake implements WalRepositoryPort {
  @override
  Future<List<CatalogItem>> getActiveCatalogItems() async => _services;

  @override
  Future<List<CatalogItemCategory>> getActiveCatalogCategories() async =>
      const <CatalogItemCategory>[
        CatalogItemCategory(id: 'cat-hair', name: 'Hair Services'),
        CatalogItemCategory(id: 'cat-spa', name: 'Nail & Spa'),
      ];
}

CatalogItem _service(String id, String name, int price, {bool isSpa = false}) => CatalogItem(
  id: id,
  sku: id,
  name: name,
  categoryId: isSpa ? 'cat-spa' : 'cat-hair',
  categoryName: isSpa ? 'Nail & Spa' : 'Hair Services',
  unitPriceMinor: Money(price, idr),
);

final List<CatalogItem> _services = <CatalogItem>[
  _service('srv-1', 'Signature Haircut', 180000),
  _service('srv-2', 'Blowout & Styling', 150000),
  _service('srv-3', 'Balayage Color', 650000),
  _service('srv-4', 'Gel Manicure', 220000, isSpa: true),
  _service('srv-5', 'Japanese Head Spa', 350000, isSpa: true),
  _service('srv-6', 'Glow Facial', 320000, isSpa: true),
];

void main() {
  setUp(() => PosTokenResolver.activate(LuminaProfile.profile.tokens));
  tearDown(() => PosTokenResolver.activate(PosTokenResolver.defaults));

  testWidgets('Lumina prices keep equal digits and a narrow separator', (tester) async {
    Future<double> widthOf(int amount) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: PosTheme.light,
          builder: idrMoneyBuilder,
          home: Center(
            child: PosCurrencyText(amountMinor: amount, style: PosTypography.titleMd),
          ),
        ),
      );
      return tester.getSize(find.byType(PosCurrencyText)).width;
    }

    final sixDigits = await widthOf(888888);
    expect(await widthOf(111111), closeTo(sixDigits, 0.5));
    final digit = await widthOf(888) - await widthOf(88);
    final separator = await widthOf(8888) - await widthOf(888) - digit;
    expect(separator, lessThan(digit * 0.6));
  });

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    final tag = '${viewport.width.toInt()}x${viewport.height.toInt()}';

    Future<void> pumpAndCompare(WidgetTester tester, Widget child, String name) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PosTheme.build(copy: LuminaProfile.profile.copy.english),
          builder: (context, inner) =>
              RepaintBoundary(key: boundaryKey, child: idrMoneyBuilder(context, inner)),
          home: child,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (_compareGoldens) {
        await expectLater(
          find.byKey(boundaryKey),
          matchesGoldenFile('goldens/lumina_${name}_$tag.png'),
        );
      }
    }

    testWidgets('Lumina register at $tag', (tester) async {
      final cart = CartBloc(
        settings: idrStoreMoney,
        heldOrderDao: _NoHeldOrders(),
        clock: FakeDualClock(),
        shiftId: 'shift-1',
        operatorId: 'op-1',
      );
      final catalog = CatalogBloc(walRepository: _SalonCatalog())
        ..add(const CatalogLoadRequested());
      cart
        ..add(CartItemAdded(_services[0]))
        ..add(CartItemAdded(_services[2]));
      addTearDown(() async {
        await cart.close();
        await catalog.close();
      });
      await pumpAndCompare(
        tester,
        MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<CatalogBloc>.value(value: catalog),
            BlocProvider<CartBloc>.value(value: cart),
          ],
          child: RegisterScreen(
            storeName: 'Lumina Salon',
            registerLabel: 'Reg 01',
            cashierShortName: 'Ayu P.',
            orderNumber: '20261201042',
            allowSplitPayment: false,
            catalogCard: const LuminaProductCardCapability(),
            extraWorkspaceTabs: const <RegisterWorkspaceTabItem>[],
            cartHeaderActionWidgets: const <Widget>[],
            headerActionWidgets: <Widget>[
              PosSecondaryButton(
                label: LuminaProfile.profile.copy.english.bookingNoun,
                leadingIcon: LucideIcons.calendarHeart,
                onPressed: () {},
              ),
            ],
            onSessionTap: () {},
            onLanguageTap: () {},
            onSplitPayment: () {},
            onCharge: () {},
          ),
        ),
        'register',
      );
    });

    testWidgets('Lumina payment methods at $tag', (tester) async {
      await pumpAndCompare(
        tester,
        Scaffold(
          body: ChoosePaymentMethodModal(
            orderNumber: '20261201042',
            totalDueMinor: 921300,
            cashRoundingDeltaMinor: 0,
            dualClock: FakeDualClock(),
            paymentRails: const <PaymentRailCapability>[
              QrisRailCapability(),
              EdcCardRailCapability(),
            ],
            policy: const PaymentMethodPolicy(
              accessMode: AccessMode.cashierAdmin,
              allowCash: false,
              allowSplitPayment: false,
              showOrderNumberCaption: true,
            ),
            onTenderSelected: (_) {},
            onOpenSplitPayment: () {},
          ),
        ),
        'payment_methods',
      );
    });
  }
}
