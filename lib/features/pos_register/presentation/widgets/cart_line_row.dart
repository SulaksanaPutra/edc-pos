import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/qty_stepper.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_state.dart';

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
  int _flashEpoch = 0;

  @override
  void didUpdateWidget(covariant CartLineRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lineItem.quantity != widget.lineItem.quantity) {
      setState(() {
        _flashEpoch += 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lineItem = widget.lineItem;
    final note = lineItem.customNote;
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
                child: CurrencyText(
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
              label: 'Remove Item ${lineItem.name}',
              child: IconButton(
                key: ValueKey<String>('cart-remove-item-${lineItem.id}'),
                tooltip: 'Remove Item',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: widget.onRemove,
                icon: const Icon(LucideIcons.trash2, color: PosColors.onErrorContainer),
              ),
            ),
          ],
        ],
      ),
    );

    if (animationsDisabled || _flashEpoch == 0) {
      return row;
    }

    return TweenAnimationBuilder<Color?>(
      key: ValueKey<int>(_flashEpoch),
      tween: ColorTween(
        begin: PosColors.primaryContainer,
        end: PosColors.primaryContainer.withValues(alpha: 0),
      ),
      duration: const Duration(milliseconds: 420),
      curve: Motion.surfaceEnterCurve,
      builder: (context, tint, child) {
        return DecoratedBox(
          decoration: BoxDecoration(color: tint, borderRadius: Radii.smRadius),
          child: child,
        );
      },
      child: row,
    );
  }
}

class OrderLineSummaryRow extends StatelessWidget {
  const OrderLineSummaryRow({
    required this.name,
    required this.unitPriceMinor,
    required this.quantity,
    required this.lineTotalMinor,
    this.customNote,
    super.key,
  });

  final String name;
  final int unitPriceMinor;
  final int quantity;
  final int lineTotalMinor;
  final String? customNote;

  @override
  Widget build(BuildContext context) {
    final note = customNote;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: PosTypography.labelLg,
                ),
                const SizedBox(height: Spacing.xs),
                CurrencyText(
                  amountMinor: unitPriceMinor,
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
          Text(
            '$quantity×',
            style: PosTypography.labelLg.copyWith(
              color: PosColors.onSurfaceVariant,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: Spacing.sm),
          SizedBox(
            width: 112,
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: CurrencyText(
                  amountMinor: lineTotalMinor,
                  textAlign: TextAlign.end,
                  style: PosTypography.labelLg,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
