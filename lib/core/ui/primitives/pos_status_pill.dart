import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';

enum StatusTone { ready, warning, critical, offline, info, neutral }

@immutable
final class _StatusPalette {
  const _StatusPalette({
    required this.background,
    required this.border,
    required this.dot,
    required this.foreground,
  });

  final Color background;
  final Color border;
  final Color dot;
  final Color foreground;
}

class PosStatusPill extends StatelessWidget {
  const PosStatusPill({
    required this.label,
    super.key,
    this.tone = StatusTone.neutral,
    this.showDot = true,
    this.showChevron = false,
    this.icon,
    this.isLive = false,
    this.semanticLabel,
    this.onTap,
  });

  final String label;
  final StatusTone tone;
  final bool showDot;
  final bool showChevron;
  final IconData? icon;
  final bool isLive;
  final String? semanticLabel;
  final VoidCallback? onTap;

  _StatusPalette _paletteForTone(StatusTone value) {
    return switch (value) {
      StatusTone.ready => const _StatusPalette(
        background: PosColors.successContainer,
        border: PosColors.success,
        dot: PosColors.success,
        foreground: PosColors.onSuccessContainer,
      ),
      StatusTone.warning => const _StatusPalette(
        background: PosColors.warningContainer,
        border: PosColors.warning,
        dot: PosColors.warning,
        foreground: PosColors.onWarningContainer,
      ),
      StatusTone.critical => const _StatusPalette(
        background: PosColors.errorContainer,
        border: PosColors.error,
        dot: PosColors.error,
        foreground: PosColors.onErrorContainer,
      ),
      StatusTone.offline => const _StatusPalette(
        background: PosColors.warningContainer,
        border: PosColors.outline,
        dot: PosColors.warning,
        foreground: PosColors.onWarning,
      ),
      StatusTone.info => const _StatusPalette(
        background: PosColors.primaryContainer,
        border: PosColors.primary,
        dot: PosColors.primary,
        foreground: PosColors.onPrimaryContainer,
      ),
      StatusTone.neutral => const _StatusPalette(
        background: PosColors.surfaceSubtle,
        border: PosColors.outlineVariant,
        dot: PosColors.onSurfaceVariant,
        foreground: PosColors.onSurface,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteForTone(tone);
    final leadingIcon = icon;

    final pill = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: Radii.pillRadius,
          border: Border.all(color: palette.border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.xs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (leadingIcon != null) ...<Widget>[
                Icon(leadingIcon, size: PosIconSize.xs, color: palette.foreground),
                const SizedBox(width: Spacing.xs),
              ] else if (showDot) ...<Widget>[
                SizedBox(
                  width: 8,
                  height: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: palette.dot, borderRadius: Radii.pillRadius),
                  ),
                ),
                const SizedBox(width: Spacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PosTypography.labelSm.copyWith(color: palette.foreground),
                ),
              ),
              if (showChevron) ...<Widget>[
                const SizedBox(width: Spacing.xs),
                Icon(LucideIcons.chevronRight, size: PosIconSize.sm, color: palette.foreground),
              ],
            ],
          ),
        ),
      ),
    );

    final tapCallback = onTap;
    if (tapCallback == null) {
      return Semantics(
        label: semanticLabel ?? label,
        liveRegion: isLive,
        excludeSemantics: true,
        child: pill,
      );
    }

    return Semantics(
      label: semanticLabel ?? label,
      button: true,
      enabled: true,
      liveRegion: isLive,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: tapCallback,
          borderRadius: Radii.pillRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(widthFactor: 1, heightFactor: 1, child: pill),
          ),
        ),
      ),
    );
  }
}
