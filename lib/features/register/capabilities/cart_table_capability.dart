import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/capabilities/contracts/cart_items_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_bloc.dart';
import 'package:pos/features/register/presentation/widgets/cart_table.dart';

final class CartTableCapability implements CartItemsCapability {
  const CartTableCapability({required this.table});

  final CartTableBloc table;

  @override
  String get id => 'cart_table';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{
    AccessMode.cashierAdmin,
    AccessMode.selfCheckout,
    AccessMode.reseller,
  };

  @override
  Widget buildItems(BuildContext context) =>
      BlocProvider<CartTableBloc>.value(value: table, child: const CartTable());
}
