import 'package:flutter/material.dart';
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

  _CountBadgePalette _paletteForTone(CountBadgeTone value) {
    return switch (value) {
      CountBadgeTone.primarySoft => const _CountBadgePalette(
        background: PosColors.primaryContainer,
        border: PosColors.primary,
        foreground: PosColors.onPrimaryContainer,
      ),
      CountBadgeTone.neutral => const _CountBadgePalette(
        background: PosColors.surfaceSubtle,
        border: PosColors.outlineVariant,
        foreground: PosColors.onSurface,
      ),
      CountBadgeTone.warning => const _CountBadgePalette(
        background: PosColors.warningContainer,
        border: PosColors.warning,
        foreground: PosColors.onWarningContainer,
      ),
      CountBadgeTone.successSoft => const _CountBadgePalette(
        background: PosColors.successContainer,
        border: PosColors.success,
        foreground: PosColors.onSuccessContainer,
      ),
      CountBadgeTone.primarySolid => const _CountBadgePalette(
        background: PosColors.primary,
        border: PosColors.primary,
        foreground: PosColors.onPrimary,
      ),
      CountBadgeTone.warningSolid => const _CountBadgePalette(
        background: PosColors.warning,
        border: PosColors.warning,
        foreground: PosColors.onWarning,
      ),
      CountBadgeTone.criticalSolid => const _CountBadgePalette(
        background: PosColors.onErrorContainer,
        border: PosColors.onErrorContainer,
        foreground: PosColors.onPrimary,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteForTone(tone);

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
