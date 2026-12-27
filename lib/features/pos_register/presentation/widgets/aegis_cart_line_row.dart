import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_qty_stepper.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:flutter/material.dart';

/// Single line-item row inside `AegisCartPanel` pairing item name, unit price,
/// [AegisQtyStepper], and tabular line total ([AegisCurrencyText]).
class AegisCartLineRow extends StatelessWidget {
  const AegisCartLineRow({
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
      padding: const EdgeInsets.symmetric(vertical: AegisSpacing.sm),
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
                  style: AegisTypography.labelLg,
                ),
                const SizedBox(height: AegisSpacing.xs),
                AegisCurrencyText(
                  amountMinor: lineItem.unitPriceMinor,
                  style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (note != null && note.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AegisSpacing.xs),
                  Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AegisSpacing.sm),
          AegisQtyStepper(
            key: ValueKey<String>('cart-qty-stepper-${lineItem.id}'),
            quantity: lineItem.quantity,
            itemName: lineItem.name,
            onDecrement: onDecrement,
            onIncrement: onIncrement,
          ),
          const SizedBox(width: AegisSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 84),
            child: AegisCurrencyText(
              amountMinor: lineItem.lineTotalMinor,
              textAlign: TextAlign.end,
              style: AegisTypography.labelLg,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onRemove != null) ...<Widget>[
            const SizedBox(width: AegisSpacing.xs),
            Semantics(
              button: true,
              label: 'Remove Item ${lineItem.name}',
              child: IconButton(
                key: ValueKey<String>('cart-remove-item-${lineItem.id}'),
                tooltip: 'Remove Item',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline_rounded, color: AegisColors.onErrorContainer),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
