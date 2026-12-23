import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Semantic tone variants for [AegisCalloutBanner].
enum AegisCalloutTone { warning, success, critical, info }

final class _CalloutToneTokens {
  const _CalloutToneTokens({
    required this.background,
    required this.border,
    required this.foreground,
    required this.defaultIcon,
  });

  final Color background;
  final Color border;
  final Color foreground;
  final IconData defaultIcon;
}

/// Semantic alert card with optional inline action row.
class AegisCalloutBanner extends StatelessWidget {
  const AegisCalloutBanner({
    required this.tone,
    required this.title,
    this.message,
    this.icon,
    this.trailing,
    this.action,
    this.borderRadius = AegisRadii.cardRadius,
    this.semanticLabel,
    this.isLiveRegion = false,
    super.key,
  });

  final AegisCalloutTone tone;
  final String title;
  final String? message;
  final IconData? icon;
  final Widget? trailing;
  final Widget? action;
  final BorderRadiusGeometry borderRadius;
  final String? semanticLabel;
  final bool isLiveRegion;

  static _CalloutToneTokens _tokensFor(AegisCalloutTone tone) {
    return switch (tone) {
      AegisCalloutTone.warning => const _CalloutToneTokens(
        background: AegisColors.warningContainer,
        border: AegisColors.warning,
        foreground: AegisColors.onWarningContainer,
        defaultIcon: Icons.warning_amber_rounded,
      ),
      AegisCalloutTone.success => const _CalloutToneTokens(
        background: AegisColors.successContainer,
        border: AegisColors.success,
        foreground: AegisColors.onSuccessContainer,
        defaultIcon: Icons.check_circle_outline_rounded,
      ),
      AegisCalloutTone.critical => const _CalloutToneTokens(
        background: AegisColors.errorContainer,
        border: AegisColors.error,
        foreground: AegisColors.onErrorContainer,
        defaultIcon: Icons.error_outline_rounded,
      ),
      AegisCalloutTone.info => const _CalloutToneTokens(
        background: AegisColors.primaryContainer,
        border: AegisColors.primary,
        foreground: AegisColors.onPrimaryContainer,
        defaultIcon: Icons.info_outline_rounded,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokensFor(tone);
    final bannerMessage = message;
    final trailingWidget = trailing;
    final actionWidget = action;

    return Semantics(
      container: true,
      liveRegion: isLiveRegion,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.background,
          borderRadius: borderRadius,
          border: Border.all(color: tokens.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AegisSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(icon ?? tokens.defaultIcon, size: 20, color: tokens.foreground),
                  const SizedBox(width: AegisSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          title,
                          style: AegisTypography.labelMd.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tokens.foreground,
                          ),
                        ),
                        if (bannerMessage != null && bannerMessage.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AegisSpacing.xs),
                          Text(
                            bannerMessage,
                            style: AegisTypography.labelSm.copyWith(
                              fontWeight: FontWeight.w400,
                              color: tokens.foreground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailingWidget != null) ...<Widget>[
                    const SizedBox(width: AegisSpacing.sm),
                    trailingWidget,
                  ],
                ],
              ),
              if (actionWidget != null) ...<Widget>[
                const SizedBox(height: AegisSpacing.md),
                actionWidget,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
