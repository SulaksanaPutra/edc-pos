import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Semantic color tones for [AegisIconBadge].
enum AegisIconBadgeTone {
  primarySoft,
  neutralSubtle,
  successSoft,
  warningSoft,
  criticalSoft,
  solidPrimary,
}

/// Supported square dimensions for [AegisIconBadge] (`36/44/48/64/88dp`).
enum AegisIconBadgeSize { sm, md, lg, xl, hero }

/// Corner geometry for [AegisIconBadge].
enum AegisIconBadgeShape { rounded, circle }

@immutable
final class _IconBadgePalette {
  const _IconBadgePalette({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

/// Rounded (`12dp`) or circular icon/initials container per
/// `docs/ui-contract.md` Section 2.1.
class AegisIconBadge extends StatelessWidget {
  const AegisIconBadge({
    super.key,
    this.icon,
    this.initials,
    this.tone = AegisIconBadgeTone.primarySoft,
    this.size = AegisIconBadgeSize.md,
    this.shape = AegisIconBadgeShape.rounded,
    this.semanticLabel,
  }) : assert(icon != null || initials != null, 'Either icon or initials must be provided.');

  final IconData? icon;
  final String? initials;
  final AegisIconBadgeTone tone;
  final AegisIconBadgeSize size;
  final AegisIconBadgeShape shape;
  final String? semanticLabel;

  _IconBadgePalette _paletteForTone(AegisIconBadgeTone value) {
    return switch (value) {
      AegisIconBadgeTone.primarySoft => const _IconBadgePalette(
        background: AegisColors.primaryContainer,
        foreground: AegisColors.onPrimaryContainer,
      ),
      AegisIconBadgeTone.neutralSubtle => const _IconBadgePalette(
        background: AegisColors.surfaceSubtle,
        foreground: AegisColors.onSurface,
      ),
      AegisIconBadgeTone.successSoft => const _IconBadgePalette(
        background: AegisColors.successContainer,
        foreground: AegisColors.onSuccessContainer,
      ),
      AegisIconBadgeTone.warningSoft => const _IconBadgePalette(
        background: AegisColors.warningContainer,
        foreground: AegisColors.onWarningContainer,
      ),
      AegisIconBadgeTone.criticalSoft => const _IconBadgePalette(
        background: AegisColors.errorContainer,
        foreground: AegisColors.onErrorContainer,
      ),
      AegisIconBadgeTone.solidPrimary => const _IconBadgePalette(
        background: AegisColors.primary,
        foreground: AegisColors.onPrimary,
      ),
    };
  }

  double _dimensionForSize(AegisIconBadgeSize value) {
    return switch (value) {
      AegisIconBadgeSize.sm => 36,
      AegisIconBadgeSize.md => 44,
      AegisIconBadgeSize.lg => 48,
      AegisIconBadgeSize.xl => 64,
      AegisIconBadgeSize.hero => 88,
    };
  }

  double _iconSizeForSize(AegisIconBadgeSize value) {
    return switch (value) {
      AegisIconBadgeSize.sm => 18,
      AegisIconBadgeSize.md => 22,
      AegisIconBadgeSize.lg => 24,
      AegisIconBadgeSize.xl => 32,
      AegisIconBadgeSize.hero => 44,
    };
  }

  TextStyle _textStyleForSize(AegisIconBadgeSize value) {
    return switch (value) {
      AegisIconBadgeSize.sm => AegisTypography.labelSm,
      AegisIconBadgeSize.md => AegisTypography.labelMd,
      AegisIconBadgeSize.lg => AegisTypography.labelLg,
      AegisIconBadgeSize.xl => AegisTypography.headlineMd,
      AegisIconBadgeSize.hero => AegisTypography.headlineLg,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteForTone(tone);
    final dimension = _dimensionForSize(size);
    final borderRadius = switch (shape) {
      AegisIconBadgeShape.rounded => AegisRadii.controlRadius,
      AegisIconBadgeShape.circle => AegisRadii.pillRadius,
    };
    final resolvedIcon = icon;
    final resolvedInitials = initials;

    final Widget content;
    if (resolvedIcon != null) {
      content = Icon(resolvedIcon, size: _iconSizeForSize(size), color: palette.foreground);
    } else {
      content = Text(
        resolvedInitials ?? '',
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: _textStyleForSize(
          size,
        ).copyWith(color: palette.foreground, fontWeight: FontWeight.w600),
      );
    }

    final badge = SizedBox(
      width: dimension,
      height: dimension,
      child: DecoratedBox(
        decoration: BoxDecoration(color: palette.background, borderRadius: borderRadius),
        child: Center(child: content),
      ),
    );

    final label = semanticLabel;
    if (label == null) {
      return badge;
    }

    return Semantics(label: label, excludeSemantics: true, child: badge);
  }
}
