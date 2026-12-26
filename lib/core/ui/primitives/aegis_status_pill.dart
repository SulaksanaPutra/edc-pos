import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Semantic color tones for [AegisStatusPill].
enum AegisStatusTone { ready, warning, critical, offline, info, neutral }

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

/// Pure UI capsule status badge per `docs/ui-contract.md` Section 2.1.
///
/// Renders a `9999dp` pill with a minimum visual height of `32dp` and expands
/// its interactive hit target to at least `48x48dp` whenever [onTap] is set.
class AegisStatusPill extends StatelessWidget {
  const AegisStatusPill({
    required this.label,
    super.key,
    this.tone = AegisStatusTone.neutral,
    this.showDot = true,
    this.showChevron = false,
    this.icon,
    this.isLive = false,
    this.semanticLabel,
    this.onTap,
  });

  final String label;
  final AegisStatusTone tone;
  final bool showDot;
  final bool showChevron;
  final IconData? icon;
  final bool isLive;
  final String? semanticLabel;
  final VoidCallback? onTap;

  _StatusPalette _paletteForTone(AegisStatusTone value) {
    return switch (value) {
      AegisStatusTone.ready => const _StatusPalette(
        background: AegisColors.successContainer,
        border: AegisColors.success,
        dot: AegisColors.success,
        foreground: AegisColors.onSuccessContainer,
      ),
      AegisStatusTone.warning => const _StatusPalette(
        background: AegisColors.warningContainer,
        border: AegisColors.warning,
        dot: AegisColors.warning,
        foreground: AegisColors.onWarningContainer,
      ),
      AegisStatusTone.critical => const _StatusPalette(
        background: AegisColors.errorContainer,
        border: AegisColors.error,
        dot: AegisColors.error,
        foreground: AegisColors.onErrorContainer,
      ),
      AegisStatusTone.offline => const _StatusPalette(
        background: AegisColors.warningContainer,
        border: AegisColors.outline,
        dot: AegisColors.warning,
        foreground: AegisColors.onWarning,
      ),
      AegisStatusTone.info => const _StatusPalette(
        background: AegisColors.primaryContainer,
        border: AegisColors.primary,
        dot: AegisColors.primary,
        foreground: AegisColors.onPrimaryContainer,
      ),
      AegisStatusTone.neutral => const _StatusPalette(
        background: AegisColors.surfaceSubtle,
        border: AegisColors.outlineVariant,
        dot: AegisColors.onSurfaceVariant,
        foreground: AegisColors.onSurface,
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
          borderRadius: AegisRadii.pillRadius,
          border: Border.all(color: palette.border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AegisSpacing.md,
            vertical: AegisSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (leadingIcon != null) ...<Widget>[
                Icon(leadingIcon, size: 14, color: palette.foreground),
                const SizedBox(width: AegisSpacing.xs),
              ] else if (showDot) ...<Widget>[
                SizedBox(
                  width: 8,
                  height: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.dot,
                      borderRadius: AegisRadii.pillRadius,
                    ),
                  ),
                ),
                const SizedBox(width: AegisSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AegisTypography.labelSm.copyWith(color: palette.foreground),
                ),
              ),
              if (showChevron) ...<Widget>[
                const SizedBox(width: AegisSpacing.xs),
                Icon(Icons.chevron_right_rounded, size: 16, color: palette.foreground),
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
          borderRadius: AegisRadii.pillRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(widthFactor: 1, heightFactor: 1, child: pill),
          ),
        ),
      ),
    );
  }
}
