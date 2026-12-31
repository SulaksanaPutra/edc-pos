import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';

class PosSecondaryButton extends StatelessWidget {
  const PosSecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.isEnabled = true,
    this.isLoading = false,
    this.isLocked = false,
    this.isExpanded = false,
    this.minHeight = 48,
    this.borderRadius,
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
  final BorderRadius? borderRadius;
  final IconData? leadingIcon;
  final String? semanticLabel;

  BorderRadius get _borderRadius => borderRadius ?? Radii.controlRadius;

  @override
  Widget build(BuildContext context) {
    final canInteract = isEnabled && !isLoading && !isLocked && onPressed != null;
    final effectiveMinHeight = minHeight < defaultMinHeight ? defaultMinHeight : minHeight;

    final backgroundColor = isLocked ? PosColors.surfaceSubtle : PosColors.surfaceContainer;
    final foregroundColor = isLocked ? PosColors.onSurfaceVariant : PosColors.onSurface;
    final textStyle = PosTypography.labelLg.copyWith(color: foregroundColor);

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
    } else if (isLocked) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.lock, size: PosIconSize.md, color: foregroundColor),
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

    final isDisabledOpacity = (!isEnabled || onPressed == null) && !isLocked && !isLoading;
    final animationsDisabled = MediaQuery.disableAnimationsOf(context);
    final labelDuration = animationsDisabled ? Duration.zero : Motion.surfaceEnter;
    final contentKey = ValueKey<String>('$isLoading|$isLocked|${leadingIcon?.codePoint}|$label');
    final animatedContent = AnimatedSwitcher(
      duration: labelDuration,
      reverseDuration: labelDuration,
      switchInCurve: Interval(0.4, 1, curve: Motion.surfaceEnterCurve),
      switchOutCurve: Interval(0.65, 1, curve: Motion.surfaceExitCurve),
      child: KeyedSubtree(key: contentKey, child: content),
    );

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
            borderRadius: _borderRadius,
            side: BorderSide(color: PosColors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canInteract ? onPressed : null,
            borderRadius: _borderRadius,
            splashColor: PosColors.surfaceSubtle,
            highlightColor: PosColors.surfaceSubtle,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: effectiveMinHeight,
                minWidth: isExpanded ? double.infinity : 48,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
                child: Center(widthFactor: isExpanded ? null : 1, child: animatedContent),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
