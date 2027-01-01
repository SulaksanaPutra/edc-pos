import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/context/catalog_card_context.dart';
import 'package:pos/core/capabilities/contracts/catalog_card_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/tenants/lumina/features/register/presentation/widgets/lumina_product_card_content.dart';

final class LuminaProductCardCapability implements CatalogCardCapability {
  const LuminaProductCardCapability();

  @override
  String get id => 'lumina_product_card';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{
    AccessMode.cashierAdmin,
    AccessMode.selfCheckout,
    AccessMode.reseller,
  };

  @override
  Widget buildCard(BuildContext buildContext, CatalogCardContext cardContext) =>
      LuminaProductCardContent(cardContext: cardContext);
}
