import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

class InsetContainer extends StatelessWidget {
  const InsetContainer({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(Spacing.md),
    this.margin,
    this.width,
    this.alignment,
    this.borderRadius = Radii.controlRadius,
    this.hasBorder = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final AlignmentGeometry? alignment;
  final BorderRadius borderRadius;
  final bool hasBorder;

  @override
  Widget build(BuildContext context) {
    final border = hasBorder ? Border.all(color: PosColors.outlineVariant) : null;

    return Container(
      width: width,
      margin: margin,
      padding: padding,
      alignment: alignment,
      decoration: BoxDecoration(
        color: PosColors.surfaceSubtle,
        borderRadius: borderRadius,
        border: border,
      ),
      child: child,
    );
  }
}
