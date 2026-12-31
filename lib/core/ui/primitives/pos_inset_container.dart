import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

enum InsetContainerTone { neutral, primary, success, warning, error }

class PosInsetContainer extends StatelessWidget {
  const PosInsetContainer({
    required this.child,
    super.key,
    this.padding,
    this.margin,
    this.width,
    this.alignment,
    this.borderRadius,
    this.hasBorder = false,
    this.tone = InsetContainerTone.neutral,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final AlignmentGeometry? alignment;
  final BorderRadius? borderRadius;
  final bool hasBorder;
  final InsetContainerTone tone;

  EdgeInsetsGeometry get _padding => padding ?? EdgeInsets.all(Spacing.md);

  BorderRadius get _borderRadius => borderRadius ?? Radii.controlRadius;

  @override
  Widget build(BuildContext context) {
    final (backgroundColor, borderColor) = switch (tone) {
      InsetContainerTone.neutral => (PosColors.surfaceSubtle, PosColors.outlineVariant),
      InsetContainerTone.primary => (PosColors.primaryContainer, PosColors.primary),
      InsetContainerTone.success => (PosColors.successContainer, PosColors.success),
      InsetContainerTone.warning => (PosColors.warningContainer, PosColors.warning),
      InsetContainerTone.error => (PosColors.errorContainer, PosColors.error),
    };
    final border = hasBorder ? Border.all(color: borderColor) : null;

    return Container(
      width: width,
      margin: margin,
      padding: _padding,
      alignment: alignment,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: _borderRadius,
        border: border,
      ),
      child: child,
    );
  }
}
