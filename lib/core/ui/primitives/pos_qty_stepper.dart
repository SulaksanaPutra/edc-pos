import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/pos_haptics.dart';

class PosQtyStepper extends StatelessWidget {
  const PosQtyStepper({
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
        color: PosColors.surfaceSubtle,
        borderRadius: Radii.controlRadius,
        border: Border.fromBorderSide(BorderSide(color: PosColors.outlineVariant)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _StepperButton(
            key: const ValueKey<String>('qty-stepper-decrement'),
            icon: LucideIcons.minus,
            semanticLabel: context.strings.common.decreaseQuantity(itemName),
            onPressed: canDecrement ? onDecrement : null,
          ),
          Semantics(
            label: context.strings.common.quantityOf(itemName, quantity),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 32),
              child: Text(
                '$quantity',
                textAlign: TextAlign.center,
                style: PosTypography.labelLg.copyWith(
                  color: PosColors.onSurface,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          _StepperButton(
            key: const ValueKey<String>('qty-stepper-increment'),
            icon: LucideIcons.plus,
            semanticLabel: context.strings.common.increaseQuantity(itemName),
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
        ? PosColors.onSurface
        : PosColors.onSurfaceVariant.withValues(alpha: 0.4);

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: Radii.controlRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed == null
              ? null
              : () {
                  PosHaptics.tap();
                  onPressed?.call();
                },
          borderRadius: Radii.controlRadius,
          splashColor: PosColors.outlineVariant,
          highlightColor: PosColors.outlineVariant,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Icon(icon, size: PosIconSize.lg, color: iconColor),
            ),
          ),
        ),
      ),
    );
  }
}
