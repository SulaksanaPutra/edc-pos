import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/widgets/cart_line_row.dart';

class CartAllItemsPanel extends StatelessWidget {
  const CartAllItemsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CartBloc>();
    return BlocConsumer<CartBloc, CartState>(
      listenWhen: (previous, current) => !previous.isEmpty && current.isEmpty,
      listener: (context, state) => Navigator.of(context).pop(),
      buildWhen: (previous, current) => previous.items != current.items,
      builder: (context, state) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final (index, line) in state.items.indexed) ...<Widget>[
            if (index > 0) Divider(height: 1, color: PosColors.outlineVariant),
            CartLineRow(
              key: ValueKey<String>('cart-all-items-line-${line.id}'),
              lineItem: line,
              onIncrement: () => bloc.add(CartItemIncremented(line.id)),
              onDecrement: () => bloc.add(CartItemDecremented(line.id)),
              onRemove: () => bloc.add(CartItemRemoved(line.id)),
            ),
          ],
        ],
      ),
    );
  }
}
