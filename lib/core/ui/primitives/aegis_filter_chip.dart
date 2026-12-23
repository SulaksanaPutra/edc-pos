import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Active visual style variants for [AegisFilterChip].
enum AegisFilterChipStyle {
  /// `#ECF0FF` fill with `#0071E3` border and `#001B3F` ink.
  primarySoft,

  /// `#1D1D1F` fill with `#FFFFFF` ink for high-contrast batch filters.
  highContrastInk,
}

/// Height variants for [AegisFilterChip].
enum AegisFilterChipSize {
  /// `48dp` visual and hit height for primary Register controls.
  regular,

  /// `40dp` visual height wrapped in a `48dp` minimum interactive hit target.
  compact,
}

@immutable
final class _FilterChipPalette {
  const _FilterChipPalette({
    required this.background,
    required this.border,
    required this.borderWidth,
    required this.foreground,
  });

  final Color background;
  final Color border;
  final double borderWidth;
  final Color foreground;
}

/// Selectable `9999dp` pill filter chip per `docs/ui-contract.md` Section 2.1.
///
/// Always guarantees at least a `48x48dp` tap target and announces accurate
/// `Semantics(selected: ...)` state.
class AegisFilterChip extends StatelessWidget {
  const AegisFilterChip({
    required this.label,
    required this.selected,
    super.key,
    this.onSelected,
    this.style = AegisFilterChipStyle.primarySoft,
    this.size = AegisFilterChipSize.regular,
    this.leadingIcon,
    this.semanticLabel,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final AegisFilterChipStyle style;
  final AegisFilterChipSize size;
  final IconData? leadingIcon;
  final String? semanticLabel;

  _FilterChipPalette _paletteForState() {
    if (!selected) {
      return const _FilterChipPalette(
        background: AegisColors.surfaceContainer,
        border: AegisColors.outlineVariant,
        borderWidth: 1,
        foreground: AegisColors.onSurface,
      );
    }

    return switch (style) {
      AegisFilterChipStyle.primarySoft => const _FilterChipPalette(
        background: AegisColors.primaryContainer,
        border: AegisColors.primary,
        borderWidth: 1.5,
        foreground: AegisColors.onPrimaryContainer,
      ),
      AegisFilterChipStyle.highContrastInk => const _FilterChipPalette(
        background: AegisColors.onSurface,
        border: AegisColors.onSurface,
        borderWidth: 1,
        foreground: AegisColors.surfaceContainer,
      ),
    };
  }

  double _visualHeightForSize(AegisFilterChipSize value) {
    return switch (value) {
      AegisFilterChipSize.regular => 48,
      AegisFilterChipSize.compact => 40,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteForState();
    final visualHeight = _visualHeightForSize(size);
    final callback = onSelected;
    final resolvedIcon = leadingIcon;

    final chip = ConstrainedBox(
      constraints: BoxConstraints(minHeight: visualHeight),
      child: AnimatedContainer(
        duration: AegisMotion.stateChange,
        curve: AegisMotion.stateChangeCurve,
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: AegisRadii.pillRadius,
          border: Border.all(color: palette.border, width: palette.borderWidth),
        ),
        padding: const EdgeInsets.symmetric(horizontal: AegisSpacing.lg, vertical: AegisSpacing.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (resolvedIcon != null) ...<Widget>[
              Icon(resolvedIcon, size: 16, color: palette.foreground),
              const SizedBox(width: AegisSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AegisTypography.labelMd.copyWith(
                  color: palette.foreground,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      enabled: callback != null,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Opacity(
        opacity: callback == null ? 0.5 : 1,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: callback == null ? null : () => callback(!selected),
            borderRadius: AegisRadii.pillRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(widthFactor: 1, heightFactor: 1, child: chip),
            ),
          ),
        ),
      ),
    );
  }
}
