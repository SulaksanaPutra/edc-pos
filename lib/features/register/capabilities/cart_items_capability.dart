import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/contracts/cart_items_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/register/presentation/widgets/cart_items_list.dart';

final class CartItemsListCapability implements CartItemsCapability {
  const CartItemsListCapability();

  @override
  String get id => 'cart_items';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{
    AccessMode.cashierAdmin,
    AccessMode.selfCheckout,
    AccessMode.reseller,
  };

  @override
  Widget buildItems(BuildContext context) => const CartItemsList();
}
