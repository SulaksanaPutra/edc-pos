import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';

enum IconBadgeTone {
  primarySoft,
  neutralSubtle,
  successSoft,
  warningSoft,
  criticalSoft,
  solidPrimary,
}

enum IconBadgeSize { sm, md, lg, xl, hero }

enum IconBadgeShape { rounded, circle }

@immutable
final class _IconBadgePalette {
  const _IconBadgePalette({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    this.icon,
    this.initials,
    this.tone = IconBadgeTone.primarySoft,
    this.size = IconBadgeSize.md,
    this.shape = IconBadgeShape.rounded,
    this.animate = false,
    this.loop = false,
    this.idleNudge = false,
    this.semanticLabel,
  }) : assert(icon != null || initials != null, 'Either icon or initials must be provided.');

  final IconData? icon;
  final String? initials;
  final IconBadgeTone tone;
  final IconBadgeSize size;
  final IconBadgeShape shape;
  final bool animate;
  final bool loop;
  final bool idleNudge;
  final String? semanticLabel;

  _IconBadgePalette _paletteForTone(IconBadgeTone value) {
    return switch (value) {
      IconBadgeTone.primarySoft => const _IconBadgePalette(
        background: PosColors.primaryContainer,
        foreground: PosColors.onPrimaryContainer,
      ),
      IconBadgeTone.neutralSubtle => const _IconBadgePalette(
        background: PosColors.surfaceSubtle,
        foreground: PosColors.onSurface,
      ),
      IconBadgeTone.successSoft => const _IconBadgePalette(
        background: PosColors.successContainer,
        foreground: PosColors.onSuccessContainer,
      ),
      IconBadgeTone.warningSoft => const _IconBadgePalette(
        background: PosColors.warningContainer,
        foreground: PosColors.onWarningContainer,
      ),
      IconBadgeTone.criticalSoft => const _IconBadgePalette(
        background: PosColors.errorContainer,
        foreground: PosColors.onErrorContainer,
      ),
      IconBadgeTone.solidPrimary => const _IconBadgePalette(
        background: PosColors.primary,
        foreground: PosColors.onPrimary,
      ),
    };
  }

  double _dimensionForSize(IconBadgeSize value) {
    return switch (value) {
      IconBadgeSize.sm => 36,
      IconBadgeSize.md => 44,
      IconBadgeSize.lg => 48,
      IconBadgeSize.xl => 64,
      IconBadgeSize.hero => 88,
    };
  }

  double _iconSizeForSize(IconBadgeSize value) {
    return switch (value) {
      IconBadgeSize.sm => PosIconSize.md,
      IconBadgeSize.md => PosIconSize.lg,
      IconBadgeSize.lg => PosIconSize.xl,
      IconBadgeSize.xl => PosIconSize.xxl,
      IconBadgeSize.hero => PosIconSize.hero,
    };
  }

  TextStyle _textStyleForSize(IconBadgeSize value) {
    return switch (value) {
      IconBadgeSize.sm => PosTypography.labelSm,
      IconBadgeSize.md => PosTypography.labelMd,
      IconBadgeSize.lg => PosTypography.labelLg,
      IconBadgeSize.xl => PosTypography.headlineMd,
      IconBadgeSize.hero => PosTypography.headlineLg,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteForTone(tone);
    final dimension = _dimensionForSize(size);
    final borderRadius = switch (shape) {
      IconBadgeShape.rounded => Radii.controlRadius,
      IconBadgeShape.circle => Radii.pillRadius,
    };
    final resolvedIcon = icon;
    final resolvedInitials = initials;

    final Widget content;
    if (resolvedIcon != null) {
      content = animate
          ? PosAnimatedIcon(
              resolvedIcon,
              size: _iconSizeForSize(size),
              color: palette.foreground,
              loop: loop,
              idleNudge: idleNudge,
            )
          : Icon(resolvedIcon, size: _iconSizeForSize(size), color: palette.foreground);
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
