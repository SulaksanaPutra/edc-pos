import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Pure UI flat white surface card (`#FFFFFF`, 1px `#E5E5EA` hairline border,
/// zero Material 3 surface tint, zero elevation) per docs/ui-contract.md 2.1.
///
/// Supports static display and interactive (`InkWell`) variants.
class AegisSurfaceCard extends StatelessWidget {
  const AegisSurfaceCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(AegisSpacing.lg),
    this.margin,
    this.borderRadius = AegisRadii.cardRadius,
    this.borderColor = AegisColors.outlineVariant,
    this.backgroundColor = AegisColors.surfaceContainer,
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
                splashColor: AegisColors.surfaceSubtle,
                highlightColor: AegisColors.surfaceSubtle,
                hoverColor: AegisColors.surface,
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
