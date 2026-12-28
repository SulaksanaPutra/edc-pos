import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/qty_stepper.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_state.dart';

class CartLineRow extends StatelessWidget {
  const CartLineRow({
    required this.lineItem,
    required this.onIncrement,
    required this.onDecrement,
    this.onRemove,
    super.key,
  });

  final CartLineItem lineItem;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final note = lineItem.customNote;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  lineItem.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: PosTypography.labelLg,
                ),
                const SizedBox(height: Spacing.xs),
                CurrencyText(
                  amountMinor: lineItem.unitPriceMinor,
                  style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (note != null && note.isNotEmpty) ...<Widget>[
                  const SizedBox(height: Spacing.xs),
                  Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: Spacing.sm),
          QtyStepper(
            key: ValueKey<String>('cart-qty-stepper-${lineItem.id}'),
            quantity: lineItem.quantity,
            itemName: lineItem.name,
            onDecrement: onDecrement,
            onIncrement: onIncrement,
          ),
          const SizedBox(width: Spacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 84),
            child: CurrencyText(
              amountMinor: lineItem.lineTotalMinor,
              textAlign: TextAlign.end,
              style: PosTypography.labelLg,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onRemove != null) ...<Widget>[
            const SizedBox(width: Spacing.xs),
            Semantics(
              button: true,
              label: 'Remove Item ${lineItem.name}',
              child: IconButton(
                key: ValueKey<String>('cart-remove-item-${lineItem.id}'),
                tooltip: 'Remove Item',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: onRemove,
                icon: const Icon(LucideIcons.trash2, color: PosColors.onErrorContainer),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
