import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Visual variant for [AegisDestructiveButton].
enum AegisDestructiveVariant { solid, outlined, tonal, textOnly }

/// Pure UI semantic destructive button (`#FF3B30`) per docs/ui-contract.md
/// Section 2.1 and ADR-0002.
///
/// Uses `#FFFFFF` ink on solid `#FF3B30` fills and `FontWeight.w700` at `16sp`
/// so all 4 variants satisfy WCAG AA `textContrastGuideline`.
class AegisDestructiveButton extends StatelessWidget {
  const AegisDestructiveButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = AegisDestructiveVariant.solid,
    this.isEnabled = true,
    this.isLoading = false,
    this.isExpanded = false,
    this.minHeight = 48,
    this.borderRadius = AegisRadii.controlRadius,
    this.leadingIcon,
    this.semanticLabel,
  });

  static const double defaultMinHeight = 48;

  final String label;
  final VoidCallback? onPressed;
  final AegisDestructiveVariant variant;
  final bool isEnabled;
  final bool isLoading;
  final bool isExpanded;
  final double minHeight;
  final BorderRadius borderRadius;
  final IconData? leadingIcon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final canInteract = isEnabled && !isLoading && onPressed != null;
    final effectiveMinHeight = minHeight < defaultMinHeight ? defaultMinHeight : minHeight;

    final Color backgroundColor;
    final Color foregroundColor;
    final BorderSide side;

    switch (variant) {
      case AegisDestructiveVariant.solid:
        backgroundColor = AegisColors.error;
        foregroundColor = AegisColors.onError;
        side = BorderSide.none;
      case AegisDestructiveVariant.outlined:
        backgroundColor = AegisColors.surfaceContainer;
        foregroundColor = AegisColors.error;
        side = const BorderSide(color: AegisColors.error);
      case AegisDestructiveVariant.tonal:
        backgroundColor = AegisColors.errorContainer;
        foregroundColor = AegisColors.onErrorContainer;
        side = BorderSide.none;
      case AegisDestructiveVariant.textOnly:
        backgroundColor = Colors.transparent;
        foregroundColor = AegisColors.error;
        side = BorderSide.none;
    }

    final textStyle = AegisTypography.labelLg.copyWith(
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
          const SizedBox(width: AegisSpacing.sm),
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
          Icon(leadingIcon, size: 18, color: foregroundColor),
          const SizedBox(width: AegisSpacing.sm),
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
          shape: RoundedRectangleBorder(borderRadius: borderRadius, side: side),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canInteract ? onPressed : null,
            borderRadius: borderRadius,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: effectiveMinHeight,
                minWidth: isExpanded ? double.infinity : 48,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AegisSpacing.lg,
                  vertical: AegisSpacing.md,
                ),
                child: Center(widthFactor: isExpanded ? null : 1, child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
