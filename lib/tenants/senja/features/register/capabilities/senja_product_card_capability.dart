import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/context/catalog_card_context.dart';
import 'package:pos/core/capabilities/contracts/catalog_card_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/tenants/senja/features/register/presentation/widgets/senja_product_card_content.dart';

final class SenjaProductCardCapability implements CatalogCardCapability {
  const SenjaProductCardCapability();

  @override
  String get id => 'senja_product_card';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{
    AccessMode.cashierAdmin,
    AccessMode.selfCheckout,
    AccessMode.reseller,
  };

  @override
  Widget buildCard(BuildContext buildContext, CatalogCardContext cardContext) =>
      SenjaProductCardContent(cardContext: cardContext);
}
