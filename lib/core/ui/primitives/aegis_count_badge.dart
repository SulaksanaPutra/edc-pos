import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Semantic color tones for [AegisCountBadge].
enum AegisCountBadgeTone {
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

/// Compact capsule counter badge enforcing `FontFeature.tabularFigures()`
/// per `docs/ui-contract.md` Section 2.1 and `TOK-04`.
class AegisCountBadge extends StatelessWidget {
  const AegisCountBadge({
    required this.label,
    super.key,
    this.tone = AegisCountBadgeTone.primarySoft,
    this.semanticLabel,
  });

  final String label;
  final AegisCountBadgeTone tone;
  final String? semanticLabel;

  _CountBadgePalette _paletteForTone(AegisCountBadgeTone value) {
    return switch (value) {
      AegisCountBadgeTone.primarySoft => const _CountBadgePalette(
        background: AegisColors.primaryContainer,
        border: AegisColors.primary,
        foreground: AegisColors.onPrimaryContainer,
      ),
      AegisCountBadgeTone.neutral => const _CountBadgePalette(
        background: AegisColors.surfaceSubtle,
        border: AegisColors.outlineVariant,
        foreground: AegisColors.onSurface,
      ),
      AegisCountBadgeTone.warning => const _CountBadgePalette(
        background: AegisColors.warningContainer,
        border: AegisColors.warning,
        foreground: AegisColors.onWarningContainer,
      ),
      AegisCountBadgeTone.successSoft => const _CountBadgePalette(
        background: AegisColors.successContainer,
        border: AegisColors.success,
        foreground: AegisColors.onSuccessContainer,
      ),
      AegisCountBadgeTone.primarySolid => const _CountBadgePalette(
        background: AegisColors.primary,
        border: AegisColors.primary,
        foreground: AegisColors.onPrimary,
      ),
      AegisCountBadgeTone.warningSolid => const _CountBadgePalette(
        background: AegisColors.warning,
        border: AegisColors.warning,
        foreground: AegisColors.onWarning,
      ),
      AegisCountBadgeTone.criticalSolid => const _CountBadgePalette(
        background: AegisColors.onErrorContainer,
        border: AegisColors.onErrorContainer,
        foreground: AegisColors.onPrimary,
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
          borderRadius: AegisRadii.pillRadius,
          border: Border.all(color: palette.border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AegisSpacing.sm,
            vertical: AegisSpacing.xs,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AegisTypography.labelSm.copyWith(
              color: palette.foreground,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
