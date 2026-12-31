import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

class PosSurfaceCard extends StatelessWidget {
  const PosSurfaceCard({
    required this.child,
    super.key,
    this.padding,
    this.margin,
    this.borderRadius,
    this.borderColor,
    this.backgroundColor,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final Color? borderColor;
  final Color? backgroundColor;
  final VoidCallback? onTap;
  final String? semanticLabel;

  EdgeInsetsGeometry get _padding => padding ?? EdgeInsets.all(Spacing.lg);

  BorderRadius get _borderRadius => borderRadius ?? Radii.cardRadius;

  Color get _borderColor => borderColor ?? PosColors.outlineVariant;

  Color get _backgroundColor => backgroundColor ?? PosColors.surfaceContainer;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: _borderRadius,
      side: BorderSide(color: _borderColor),
    );

    final innerContent = Padding(padding: _padding, child: child);

    final surfaceBody = onTap != null
        ? Semantics(
            button: true,
            enabled: true,
            label: semanticLabel,
            excludeSemantics: semanticLabel != null,
            child: Material(
              color: _backgroundColor,
              surfaceTintColor: Colors.transparent,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                borderRadius: _borderRadius,
                splashColor: PosColors.surfaceSubtle,
                highlightColor: PosColors.surfaceSubtle,
                hoverColor: PosColors.surface,
                child: innerContent,
              ),
            ),
          )
        : Material(
            color: _backgroundColor,
            surfaceTintColor: Colors.transparent,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: innerContent,
          );

    final marginValue = margin;
    if (marginValue != null) {
      return Padding(padding: marginValue, child: surfaceBody);
    }
    return surfaceBody;
  }
}
