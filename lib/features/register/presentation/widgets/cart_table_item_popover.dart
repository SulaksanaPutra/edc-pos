import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_anchored_popover.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_icon_button.dart';
import 'package:pos/core/ui/primitives/pos_qty_stepper.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';

class CartTableItemPopover extends StatelessWidget {
  const CartTableItemPopover({required this.lineId, super.key});

  final String lineId;

  static void open({
    required BuildContext context,
    required Rect anchorRect,
    required String lineId,
  }) {
    final bloc = context.read<CartBloc>();
    final line = _find(bloc.state, lineId);
    if (line == null) {
      return;
    }
    unawaited(
      PosAnchoredPopover.show<void>(
        context: context,
        anchorRect: anchorRect,
        title: context.strings.register.itemName(line.sku, line.name),
        padding: EdgeInsets.all(Spacing.md),
        child: BlocProvider<CartBloc>.value(
          value: bloc,
          child: CartTableItemPopover(lineId: lineId),
        ),
      ),
    );
  }

  static CartLineItem? _find(CartState state, String lineId) {
    for (final line in state.items) {
      if (line.id == lineId) {
        return line;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CartBloc>();
    return BlocConsumer<CartBloc, CartState>(
      listenWhen: (previous, current) =>
          _find(previous, lineId) != null && _find(current, lineId) == null,
      listener: (context, state) => Navigator.of(context).pop(),
      builder: (context, state) {
        final line = _find(state, lineId);
        if (line == null) {
          return const SizedBox.shrink();
        }
        final itemName = context.strings.register.itemName(line.sku, line.name);
        return Row(
          children: <Widget>[
            PosQtyStepper(
              key: ValueKey<String>('cart-qty-stepper-${line.id}'),
              quantity: line.quantity,
              itemName: itemName,
              onDecrement: () => bloc.add(CartItemDecremented(line.id)),
              onIncrement: () => bloc.add(CartItemIncremented(line.id)),
            ),
            SizedBox(width: Spacing.sm),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: PosCurrencyText(
                  amountMinor: line.lineTotalMinor,
                  style: PosTypography.labelLg,
                  maxLines: 1,
                ),
              ),
            ),
            SizedBox(width: Spacing.xs),
            Semantics(
              button: true,
              label: context.strings.register.removeItemNamed(itemName),
              child: PosIconButton(
                key: ValueKey<String>('cart-remove-item-${line.id}'),
                tooltip: context.strings.register.removeItem,
                onPressed: () => bloc.add(CartItemRemoved(line.id)),
                icon: LucideIcons.trash2,
                color: PosColors.onErrorContainer,
              ),
            ),
          ],
        );
      },
    );
  }
}
