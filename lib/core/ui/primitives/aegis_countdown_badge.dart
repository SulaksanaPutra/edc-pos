import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

enum AegisCountdownVariant { pill, hero }

enum AegisCountdownTone { neutral, warning, critical, info }

final class _CountdownToneStyle {
  const _CountdownToneStyle({
    required this.background,
    required this.border,
    required this.foreground,
  });

  final Color background;
  final Color border;
  final Color foreground;
}

class AegisCountdownBadge extends StatelessWidget {
  const AegisCountdownBadge({
    required this.remainingMs,
    super.key,
    this.variant = AegisCountdownVariant.pill,
    this.tone = AegisCountdownTone.neutral,
    this.prefix,
    this.suffix,
    this.icon,
    this.showHoursWhenNeeded = true,
    this.semanticLabel,
  });

  final int remainingMs;

  final AegisCountdownVariant variant;

  final AegisCountdownTone tone;

  final String? prefix;

  final String? suffix;

  final IconData? icon;

  final bool showHoursWhenNeeded;

  final String? semanticLabel;

  static String formatRemainingMs(int remainingMs, {bool showHoursWhenNeeded = true}) {
    final clampedMs = remainingMs < 0 ? 0 : remainingMs;
    final totalSeconds = (clampedMs + 999) ~/ 1000;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    if (showHoursWhenNeeded && hours > 0) {
      final paddedMinutes = minutes.toString().padLeft(2, '0');
      return '${hours}h ${paddedMinutes}m';
    }

    final totalMinutes = totalSeconds ~/ 60;
    final paddedMinutes = totalMinutes.toString().padLeft(2, '0');
    final paddedSeconds = seconds.toString().padLeft(2, '0');
    return '$paddedMinutes:$paddedSeconds';
  }

  static _CountdownToneStyle _styleFor(AegisCountdownTone tone) {
    return switch (tone) {
      AegisCountdownTone.neutral => const _CountdownToneStyle(
        background: AegisColors.surfaceSubtle,
        border: AegisColors.outlineVariant,
        foreground: AegisColors.onSurface,
      ),
      AegisCountdownTone.warning => const _CountdownToneStyle(
        background: AegisColors.warningContainer,
        border: AegisColors.warning,
        foreground: AegisColors.onWarningContainer,
      ),
      AegisCountdownTone.critical => const _CountdownToneStyle(
        background: AegisColors.errorContainer,
        border: AegisColors.error,
        foreground: AegisColors.onErrorContainer,
      ),
      AegisCountdownTone.info => const _CountdownToneStyle(
        background: AegisColors.primaryContainer,
        border: AegisColors.primary,
        foreground: AegisColors.onPrimaryContainer,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final formattedDuration = formatRemainingMs(
      remainingMs,
      showHoursWhenNeeded: showHoursWhenNeeded,
    );
    final label = '${prefix ?? ''}$formattedDuration${suffix ?? ''}';
    final toneStyle = _styleFor(tone);
    final leadingIcon = icon;

    final content = switch (variant) {
      AegisCountdownVariant.hero => Text(
        label,
        style: AegisTypography.displayLg.copyWith(
          color: tone == AegisCountdownTone.neutral ? AegisColors.error : toneStyle.foreground,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
      AegisCountdownVariant.pill => DecoratedBox(
        decoration: BoxDecoration(
          color: toneStyle.background,
          borderRadius: AegisRadii.pillRadius,
          border: Border.all(color: toneStyle.border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AegisSpacing.md,
              vertical: AegisSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (leadingIcon != null) ...<Widget>[
                  Icon(leadingIcon, size: 14, color: toneStyle.foreground),
                  const SizedBox(width: AegisSpacing.xs),
                ],
                Text(
                  label,
                  style: AegisTypography.labelSm.copyWith(
                    color: toneStyle.foreground,
                    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    };

    return Semantics(container: true, label: semanticLabel ?? label, child: content);
  }
}
