import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

class AegisInsetContainer extends StatelessWidget {
  const AegisInsetContainer({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(AegisSpacing.md),
    this.margin,
    this.width,
    this.alignment,
    this.borderRadius = AegisRadii.controlRadius,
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
    final border = hasBorder ? Border.all(color: AegisColors.outlineVariant) : null;

    return Container(
      width: width,
      margin: margin,
      padding: padding,
      alignment: alignment,
      decoration: BoxDecoration(
        color: AegisColors.surfaceSubtle,
        borderRadius: borderRadius,
        border: border,
      ),
      child: child,
    );
  }
}
