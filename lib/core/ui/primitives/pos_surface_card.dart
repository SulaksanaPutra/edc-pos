import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

class PosSurfaceCard extends StatelessWidget {
  const PosSurfaceCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(Spacing.lg),
    this.margin,
    this.borderRadius = Radii.cardRadius,
    this.borderColor = PosColors.outlineVariant,
    this.backgroundColor = PosColors.surfaceContainer,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius borderRadius;
  final Color borderColor;
  final Color backgroundColor;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: borderRadius,
      side: BorderSide(color: borderColor),
    );

    final innerContent = Padding(padding: padding, child: child);

    final surfaceBody = onTap != null
        ? Semantics(
            button: true,
            enabled: true,
            label: semanticLabel,
            excludeSemantics: semanticLabel != null,
            child: Material(
              color: backgroundColor,
              surfaceTintColor: Colors.transparent,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                borderRadius: borderRadius,
                splashColor: PosColors.surfaceSubtle,
                highlightColor: PosColors.surfaceSubtle,
                hoverColor: PosColors.surface,
                child: innerContent,
              ),
            ),
          )
        : Material(
            color: backgroundColor,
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
