import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Pure UI outlined surface button (`#FFFFFF` fill, 1px `#E5E5EA` border,
/// `#1D1D1F` text, `minHeight >= 48dp`) per docs/ui-contract.md Section 2.1.
///
/// Includes an `isLocked` muted variant (`#EFEFF4` fill, leading lock icon,
/// disabled semantics).
class AegisSecondaryButton extends StatelessWidget {
  const AegisSecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.isEnabled = true,
    this.isLoading = false,
    this.isLocked = false,
    this.isExpanded = false,
    this.minHeight = 48,
    this.borderRadius = AegisRadii.controlRadius,
    this.leadingIcon,
    this.semanticLabel,
  });

  static const double defaultMinHeight = 48;
  static const double operatorMinHeight = 52;

  final String label;
  final VoidCallback? onPressed;
  final bool isEnabled;
  final bool isLoading;
  final bool isLocked;
  final bool isExpanded;
  final double minHeight;
  final BorderRadius borderRadius;
  final IconData? leadingIcon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final canInteract = isEnabled && !isLoading && !isLocked && onPressed != null;
    final effectiveMinHeight = minHeight < defaultMinHeight ? defaultMinHeight : minHeight;

    final backgroundColor = isLocked ? AegisColors.surfaceSubtle : AegisColors.surfaceContainer;
    final foregroundColor = isLocked ? AegisColors.onSurfaceVariant : AegisColors.onSurface;
    final textStyle = AegisTypography.labelLg.copyWith(color: foregroundColor);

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
    } else if (isLocked) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline, size: 18, color: foregroundColor),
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

    final isDisabledOpacity = (!isEnabled || onPressed == null) && !isLocked && !isLoading;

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
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: const BorderSide(color: AegisColors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canInteract ? onPressed : null,
            borderRadius: borderRadius,
            splashColor: AegisColors.surfaceSubtle,
            highlightColor: AegisColors.surfaceSubtle,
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
