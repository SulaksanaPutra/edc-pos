import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_icon_button.dart';
import 'package:pos/core/ui/primitives/pos_qty_stepper.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';

class CartLineRow extends StatefulWidget {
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
  State<CartLineRow> createState() => _CartLineRowState();
}

class _CartLineRowState extends State<CartLineRow> {
  final ValueNotifier<int> _flashEpoch = ValueNotifier<int>(0);

  @override
  void didUpdateWidget(covariant CartLineRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lineItem.quantity != widget.lineItem.quantity) {
      _flashEpoch.value += 1;
    }
  }

  @override
  void dispose() {
    _flashEpoch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lineItem = widget.lineItem;
    final itemName = context.strings.register.itemName(lineItem.sku, lineItem.name);
    final animationsDisabled = MediaQuery.disableAnimationsOf(context);

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  itemName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: PosTypography.labelLg,
                ),
                const SizedBox(height: Spacing.xs),
                PosCurrencyText(
                  amountMinor: lineItem.unitPriceMinor,
                  style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: Spacing.sm),
          PosQtyStepper(
            key: ValueKey<String>('cart-qty-stepper-${lineItem.id}'),
            quantity: lineItem.quantity,
            itemName: itemName,
            onDecrement: widget.onDecrement,
            onIncrement: widget.onIncrement,
          ),
          const SizedBox(width: Spacing.sm),
          SizedBox(
            width: 112,
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: PosCurrencyText(
                  amountMinor: lineItem.lineTotalMinor,
                  textAlign: TextAlign.end,
                  style: PosTypography.labelLg,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ),
          ),
          if (widget.onRemove != null) ...<Widget>[
            const SizedBox(width: Spacing.xs),
            Semantics(
              button: true,
              label: context.strings.register.removeItemNamed(itemName),
              child: PosIconButton(
                key: ValueKey<String>('cart-remove-item-${lineItem.id}'),
                tooltip: context.strings.register.removeItem,
                onPressed: widget.onRemove,
                icon: LucideIcons.trash2,
                color: PosColors.onErrorContainer,
              ),
            ),
          ],
        ],
      ),
    );

    if (animationsDisabled) {
      return row;
    }

    return ValueListenableBuilder<int>(
      valueListenable: _flashEpoch,
      builder: (context, flashEpoch, child) {
        if (flashEpoch == 0) {
          return child ?? row;
        }
        return TweenAnimationBuilder<Color?>(
          key: ValueKey<int>(flashEpoch),
          tween: ColorTween(
            begin: PosColors.primaryContainer,
            end: PosColors.primaryContainer.withValues(alpha: 0),
          ),
          duration: const Duration(milliseconds: 420),
          curve: Motion.surfaceEnterCurve,
          builder: (context, tint, animatedChild) {
            return DecoratedBox(
              decoration: BoxDecoration(color: tint, borderRadius: Radii.smRadius),
              child: animatedChild,
            );
          },
          child: child,
        );
      },
      child: row,
    );
  }
}
