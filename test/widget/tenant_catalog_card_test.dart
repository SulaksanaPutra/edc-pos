import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/di/shared_di_registrar.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';
import 'package:pos/tenants/tenant_resolver.dart';

import '../unit/support/store_money_fixtures.dart';

const CatalogItem _item = CatalogItem(
  id: 'srv-1',
  sku: 'srv-1',
  name: 'Keratin Smoothing Treatment With Blowout And Styling',
  categoryId: 'cat-hair',
  categoryName: 'Hair Services',
  unitPriceMinor: Money(12850000, idr),
);

void main() {
  tearDown(() => PosTokenResolver.activate(PosTokenResolver.defaults));

  for (final module in TenantResolver.registeredModules) {
    for (final quantity in const <int>[0, 12]) {
      testWidgets('${module.profile.id} catalog card keeps the shared behavior at x$quantity', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        PosTokenResolver.activate(module.profile.tokens);
        final card = buildActiveTenantCapabilities(
          tenant: module,
          storeSettings: const FixedStoreSettings(),
        ).catalogCard;
        expect(card, isNotNull);
        CatalogItem? tapped;

        await tester.pumpWidget(
          MaterialApp(
            theme: PosTheme.light,
            builder: idrMoneyBuilder,
            home: Center(
              child: SizedBox(
                width: 171,
                height: 236,
                child: ProductTile(
                  item: _item,
                  inCartQuantity: quantity,
                  card: card!,
                  onTap: (item) => tapped = item,
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text(_item.name), findsOneWidget);
        expect(find.text('Rp 12.850.000'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('product-in-cart-badge-srv-1')),
          quantity > 0 ? findsOneWidget : findsNothing,
        );
        expect(find.bySemanticsLabel(RegExp(_item.name)), findsOneWidget);

        await tester.tap(find.byType(ProductTile));
        await tester.pumpAndSettle();
        expect(tapped, _item);
        semantics.dispose();
      });
    }
  }
}
