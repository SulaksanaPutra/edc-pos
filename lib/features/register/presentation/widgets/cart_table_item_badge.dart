import 'package:flutter/material.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';

class CartTableItemBadge extends StatelessWidget {
  const CartTableItemBadge({required this.line, super.key});

  final CartLineItem line;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Align(
          alignment: Alignment.topRight,
          child: PosCountBadge(label: '×${line.quantity}'),
        ),
      ),
    );
  }
}
