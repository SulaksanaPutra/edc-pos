import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/common_strings.dart';
import 'package:pos/core/copy/strings/common_strings_en.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';

enum CountdownVariant { pill, hero }

enum CountdownTone { neutral, warning, critical, info }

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

class PosCountdownBadge extends StatelessWidget {
  const PosCountdownBadge({
    required this.remainingMs,
    super.key,
    this.variant = CountdownVariant.pill,
    this.tone = CountdownTone.neutral,
    this.prefix,
    this.suffix,
    this.icon,
    this.showHoursWhenNeeded = true,
    this.semanticLabel,
  });

  final int remainingMs;

  final CountdownVariant variant;

  final CountdownTone tone;

  final String? prefix;

  final String? suffix;

  final IconData? icon;

  final bool showHoursWhenNeeded;

  final String? semanticLabel;

  static String formatRemainingMs(
    int remainingMs, {
    bool showHoursWhenNeeded = true,
    CommonStrings strings = const CommonStringsEn(),
  }) {
    final clampedMs = remainingMs < 0 ? 0 : remainingMs;
    final totalSeconds = (clampedMs + 999) ~/ 1000;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    if (showHoursWhenNeeded && hours > 0) {
      final paddedMinutes = minutes.toString().padLeft(2, '0');
      return strings.hoursMinutes(hours, paddedMinutes);
    }

    final totalMinutes = totalSeconds ~/ 60;
    final paddedMinutes = totalMinutes.toString().padLeft(2, '0');
    final paddedSeconds = seconds.toString().padLeft(2, '0');
    return '$paddedMinutes:$paddedSeconds';
  }

  static _CountdownToneStyle _styleFor(CountdownTone tone) {
    return switch (tone) {
      CountdownTone.neutral => const _CountdownToneStyle(
        background: PosColors.surfaceSubtle,
        border: PosColors.outlineVariant,
        foreground: PosColors.onSurface,
      ),
      CountdownTone.warning => const _CountdownToneStyle(
        background: PosColors.warningContainer,
        border: PosColors.warning,
        foreground: PosColors.onWarningContainer,
      ),
      CountdownTone.critical => const _CountdownToneStyle(
        background: PosColors.errorContainer,
        border: PosColors.error,
        foreground: PosColors.onErrorContainer,
      ),
      CountdownTone.info => const _CountdownToneStyle(
        background: PosColors.primaryContainer,
        border: PosColors.primary,
        foreground: PosColors.onPrimaryContainer,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final formattedDuration = formatRemainingMs(
      remainingMs,
      showHoursWhenNeeded: showHoursWhenNeeded,
      strings: context.strings.common,
    );
    final label = '${prefix ?? ''}$formattedDuration${suffix ?? ''}';
    final toneStyle = _styleFor(tone);
    final leadingIcon = icon;

    final content = switch (variant) {
      CountdownVariant.hero => Text(
        label,
        style: PosTypography.displayLg.copyWith(
          color: tone == CountdownTone.neutral ? PosColors.error : toneStyle.foreground,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
      CountdownVariant.pill => DecoratedBox(
        decoration: BoxDecoration(
          color: toneStyle.background,
          borderRadius: Radii.pillRadius,
          border: Border.all(color: toneStyle.border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (leadingIcon != null) ...<Widget>[
                  Icon(leadingIcon, size: PosIconSize.xs, color: toneStyle.foreground),
                  const SizedBox(width: Spacing.xs),
                ],
                Text(
                  label,
                  style: PosTypography.labelSm.copyWith(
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
