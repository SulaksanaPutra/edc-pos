import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/context/catalog_card_context.dart';
import 'package:pos/core/capabilities/contracts/catalog_card_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/register/presentation/widgets/product_card_content.dart';

final class ProductCardCapability implements CatalogCardCapability {
  const ProductCardCapability();

  @override
  String get id => 'product_card';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{
    AccessMode.cashierAdmin,
    AccessMode.selfCheckout,
    AccessMode.reseller,
  };

  @override
  Widget buildCard(BuildContext buildContext, CatalogCardContext cardContext) =>
      ProductCardContent(cardContext: cardContext);
}
