import 'package:flutter/material.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';

enum CountBadgeTone {
  primarySoft,
  neutral,
  warning,
  successSoft,
  primarySolid,
  warningSolid,
  criticalSolid,
}

@immutable
final class _CountBadgePalette {
  const _CountBadgePalette({
    required this.background,
    required this.border,
    required this.foreground,
  });

  final Color background;
  final Color border;
  final Color foreground;
}

class PosCountBadge extends StatelessWidget {
  const PosCountBadge({
    required this.label,
    super.key,
    this.tone = CountBadgeTone.primarySoft,
    this.semanticLabel,
  });

  final String label;
  final CountBadgeTone tone;
  final String? semanticLabel;

  _CountBadgePalette _paletteForTone(CountBadgeTone value, PosPalette posColors) {
    return switch (value) {
      CountBadgeTone.primarySoft => _CountBadgePalette(
        background: posColors.primaryContainer,
        border: posColors.primary,
        foreground: posColors.onPrimaryContainer,
      ),
      CountBadgeTone.neutral => _CountBadgePalette(
        background: posColors.surfaceSubtle,
        border: posColors.outlineVariant,
        foreground: posColors.onSurface,
      ),
      CountBadgeTone.warning => _CountBadgePalette(
        background: posColors.warningContainer,
        border: posColors.warning,
        foreground: posColors.onWarningContainer,
      ),
      CountBadgeTone.successSoft => _CountBadgePalette(
        background: posColors.successContainer,
        border: posColors.success,
        foreground: posColors.onSuccessContainer,
      ),
      CountBadgeTone.primarySolid => _CountBadgePalette(
        background: posColors.primary,
        border: posColors.primary,
        foreground: posColors.onPrimary,
      ),
      CountBadgeTone.warningSolid => _CountBadgePalette(
        background: posColors.warning,
        border: posColors.warning,
        foreground: posColors.onWarning,
      ),
      CountBadgeTone.criticalSolid => _CountBadgePalette(
        background: posColors.onErrorContainer,
        border: posColors.onErrorContainer,
        foreground: posColors.onPrimary,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteForTone(tone, context.posColors);

    return Semantics(
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: Radii.pillRadius,
          border: Border.all(color: palette.border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: Spacing.xs),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PosTypography.labelSm.copyWith(
              color: palette.foreground,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
