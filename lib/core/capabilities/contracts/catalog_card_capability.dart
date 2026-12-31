import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/context/catalog_card_context.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';

abstract interface class CatalogCardCapability implements PosCapability {
  Widget buildCard(BuildContext buildContext, CatalogCardContext cardContext);
}
