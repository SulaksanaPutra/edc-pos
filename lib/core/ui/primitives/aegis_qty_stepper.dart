import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Grouped `#EFEFF4` quantity stepper with tabular integer count and
/// accessible `>= 48dp` `-` / `+` hit zones per docs/ui-contract.md 2.1.
class AegisQtyStepper extends StatelessWidget {
  const AegisQtyStepper({
    required this.quantity,
    required this.itemName,
    super.key,
    this.onDecrement,
    this.onIncrement,
    this.minQuantity = 1,
    this.maxQuantity,
  });

  final int quantity;
  final String itemName;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final int minQuantity;
  final int? maxQuantity;

  @override
  Widget build(BuildContext context) {
    final canDecrement = onDecrement != null && quantity >= minQuantity;
    final maxQty = maxQuantity;
    final canIncrement = onIncrement != null && (maxQty == null || quantity < maxQty);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AegisColors.surfaceSubtle,
        borderRadius: AegisRadii.controlRadius,
        border: Border.fromBorderSide(BorderSide(color: AegisColors.outlineVariant)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _StepperButton(
            key: const ValueKey<String>('qty-stepper-decrement'),
            icon: Icons.remove,
            semanticLabel: 'Decrease quantity for $itemName',
            onPressed: canDecrement ? onDecrement : null,
          ),
          Semantics(
            label: 'Quantity for $itemName: $quantity',
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 32),
              child: Text(
                '$quantity',
                textAlign: TextAlign.center,
                style: AegisTypography.labelLg.copyWith(
                  color: AegisColors.onSurface,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          _StepperButton(
            key: const ValueKey<String>('qty-stepper-increment'),
            icon: Icons.add,
            semanticLabel: 'Increase quantity for $itemName',
            onPressed: canIncrement ? onIncrement : null,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final iconColor = enabled
        ? AegisColors.onSurface
        : AegisColors.onSurfaceVariant.withValues(alpha: 0.4);

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: AegisRadii.controlRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          borderRadius: AegisRadii.controlRadius,
          splashColor: AegisColors.outlineVariant,
          highlightColor: AegisColors.outlineVariant,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(child: Icon(icon, size: 20, color: iconColor)),
          ),
        ),
      ),
    );
  }
}
