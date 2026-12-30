import 'package:flutter/material.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/pos_haptics.dart';

enum PosFilterChipStyle { primarySoft, highContrastInk }

enum PosFilterChipSize { regular, compact }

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

class PosFilterChip extends StatelessWidget {
  const PosFilterChip({
    required this.label,
    required this.selected,
    super.key,
    this.onSelected,
    this.style = PosFilterChipStyle.primarySoft,
    this.size = PosFilterChipSize.regular,
    this.leadingIcon,
    this.semanticLabel,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final PosFilterChipStyle style;
  final PosFilterChipSize size;
  final IconData? leadingIcon;
  final String? semanticLabel;

  _FilterChipPalette _paletteForState(PosPalette posColors) {
    if (!selected) {
      return _FilterChipPalette(
        background: posColors.surfaceContainer,
        border: posColors.outlineVariant,
        borderWidth: 1,
        foreground: posColors.onSurface,
      );
    }

    return switch (style) {
      PosFilterChipStyle.primarySoft => _FilterChipPalette(
        background: posColors.primaryContainer,
        border: posColors.primary,
        borderWidth: 1.5,
        foreground: posColors.onPrimaryContainer,
      ),
      PosFilterChipStyle.highContrastInk => _FilterChipPalette(
        background: posColors.onSurface,
        border: posColors.onSurface,
        borderWidth: 1,
        foreground: posColors.surfaceContainer,
      ),
    };
  }

  double _visualHeightForSize(PosFilterChipSize value) {
    return switch (value) {
      PosFilterChipSize.regular => 48,
      PosFilterChipSize.compact => 40,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteForState(context.posColors);
    final visualHeight = _visualHeightForSize(size);
    final callback = onSelected;
    final resolvedIcon = leadingIcon;

    final chip = ConstrainedBox(
      constraints: BoxConstraints(minHeight: visualHeight),
      child: AnimatedContainer(
        duration: Motion.stateChange,
        curve: Motion.stateChangeCurve,
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: Radii.pillRadius,
          border: Border.all(color: palette.border, width: palette.borderWidth),
        ),
        padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (resolvedIcon != null) ...<Widget>[
              Icon(resolvedIcon, size: PosIconSize.sm, color: palette.foreground),
              const SizedBox(width: Spacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PosTypography.labelMd.copyWith(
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
            onTap: callback == null
                ? null
                : () {
                    PosHaptics.tap();
                    callback(!selected);
                  },
            borderRadius: Radii.pillRadius,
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
