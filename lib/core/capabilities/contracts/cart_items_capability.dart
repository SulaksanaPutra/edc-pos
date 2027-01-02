import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';

abstract interface class CartItemsCapability implements PosCapability {
  Widget buildItems(BuildContext context);
}
