import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/widgets/cart_line_row.dart';

class CartItemsList extends StatelessWidget {
  const CartItemsList({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CartBloc>();
    return BlocBuilder<CartBloc, CartState>(
      buildWhen: (previous, current) => previous.items != current.items,
      builder: (context, state) => ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.xs),
        itemCount: state.items.length,
        separatorBuilder: (context, index) => Divider(height: 1, color: PosColors.outlineVariant),
        itemBuilder: (context, index) {
          final line = state.items[index];
          return CartLineRow(
            key: ValueKey<String>('cart-line-${line.id}'),
            lineItem: line,
            onIncrement: () => bloc.add(CartItemIncremented(line.id)),
            onDecrement: () => bloc.add(CartItemDecremented(line.id)),
            onRemove: () => bloc.add(CartItemRemoved(line.id)),
          );
        },
      ),
    );
  }
}
