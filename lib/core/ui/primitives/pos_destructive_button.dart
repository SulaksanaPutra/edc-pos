import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

enum DestructiveVariant { solid, outlined, tonal, textOnly }

class PosDestructiveButton extends StatelessWidget {
  const PosDestructiveButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = DestructiveVariant.solid,
    this.isEnabled = true,
    this.isLoading = false,
    this.isExpanded = false,
    this.minHeight = 48,
    this.borderRadius,
    this.leadingIcon,
    this.semanticLabel,
  });

  static const double defaultMinHeight = 48;

  final String label;
  final VoidCallback? onPressed;
  final DestructiveVariant variant;
  final bool isEnabled;
  final bool isLoading;
  final bool isExpanded;
  final double minHeight;
  final BorderRadius? borderRadius;
  final IconData? leadingIcon;
  final String? semanticLabel;

  BorderRadius get _borderRadius => borderRadius ?? Radii.controlRadius;

  @override
  Widget build(BuildContext context) {
    final canInteract = isEnabled && !isLoading && onPressed != null;
    final effectiveMinHeight = minHeight < defaultMinHeight ? defaultMinHeight : minHeight;

    final Color backgroundColor;
    final Color foregroundColor;
    final BorderSide side;

    switch (variant) {
      case DestructiveVariant.solid:
        backgroundColor = PosColors.error;
        foregroundColor = PosColors.onError;
        side = BorderSide.none;
      case DestructiveVariant.outlined:
        backgroundColor = PosColors.surfaceContainer;
        foregroundColor = PosColors.error;
        side = BorderSide(color: PosColors.error);
      case DestructiveVariant.tonal:
        backgroundColor = PosColors.errorContainer;
        foregroundColor = PosColors.onErrorContainer;
        side = BorderSide.none;
      case DestructiveVariant.textOnly:
        backgroundColor = Colors.transparent;
        foregroundColor = PosColors.error;
        side = BorderSide.none;
    }

    final textStyle = PosTypography.labelLg.copyWith(
      color: foregroundColor,
      fontWeight: FontWeight.w700,
    );

    final Widget content;
    if (isLoading) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
            ),
          ),
          SizedBox(width: Spacing.sm),
          Flexible(
            child: Text(label, style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      );
    } else if (leadingIcon != null) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(leadingIcon, size: PosIconSize.md, color: foregroundColor),
          SizedBox(width: Spacing.sm),
          Flexible(
            child: Text(label, style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      );
    } else {
      content = Text(label, style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis);
    }

    final isDisabledOpacity = (!isEnabled || onPressed == null) && !isLoading;

    return Semantics(
      button: true,
      enabled: canInteract,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Opacity(
        opacity: isDisabledOpacity ? 0.4 : 1,
        child: Material(
          color: backgroundColor,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: _borderRadius, side: side),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canInteract ? onPressed : null,
            borderRadius: _borderRadius,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: effectiveMinHeight,
                minWidth: isExpanded ? double.infinity : 48,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
                child: Center(widthFactor: isExpanded ? null : 1, child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
