import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';

enum CalloutTone { warning, success, critical, info }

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

class PosCalloutBanner extends StatelessWidget {
  const PosCalloutBanner({
    required this.tone,
    required this.title,
    this.message,
    this.icon,
    this.trailing,
    this.action,
    this.borderRadius = Radii.cardRadius,
    this.semanticLabel,
    this.isLiveRegion = false,
    super.key,
  });

  final CalloutTone tone;
  final String title;
  final String? message;
  final IconData? icon;
  final Widget? trailing;
  final Widget? action;
  final BorderRadiusGeometry borderRadius;
  final String? semanticLabel;
  final bool isLiveRegion;

  static _CalloutToneTokens _tokensFor(CalloutTone tone) {
    return switch (tone) {
      CalloutTone.warning => const _CalloutToneTokens(
        background: PosColors.warningContainer,
        border: PosColors.warning,
        foreground: PosColors.onWarningContainer,
        defaultIcon: LucideIcons.triangleAlert,
      ),
      CalloutTone.success => const _CalloutToneTokens(
        background: PosColors.successContainer,
        border: PosColors.success,
        foreground: PosColors.onSuccessContainer,
        defaultIcon: LucideIcons.circleCheck,
      ),
      CalloutTone.critical => const _CalloutToneTokens(
        background: PosColors.errorContainer,
        border: PosColors.error,
        foreground: PosColors.onErrorContainer,
        defaultIcon: LucideIcons.circleAlert,
      ),
      CalloutTone.info => const _CalloutToneTokens(
        background: PosColors.primaryContainer,
        border: PosColors.primary,
        foreground: PosColors.onPrimaryContainer,
        defaultIcon: LucideIcons.info,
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
          padding: const EdgeInsets.all(Spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  PosAnimatedIcon(
                    icon ?? tokens.defaultIcon,
                    size: PosIconSize.lg,
                    color: tokens.foreground,
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          title,
                          style: PosTypography.labelMd.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tokens.foreground,
                          ),
                        ),
                        if (bannerMessage != null && bannerMessage.isNotEmpty) ...<Widget>[
                          const SizedBox(height: Spacing.xs),
                          Text(
                            bannerMessage,
                            style: PosTypography.labelSm.copyWith(
                              fontWeight: FontWeight.w400,
                              color: tokens.foreground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailingWidget != null) ...<Widget>[
                    const SizedBox(width: Spacing.sm),
                    trailingWidget,
                  ],
                ],
              ),
              if (actionWidget != null) ...<Widget>[
                const SizedBox(height: Spacing.md),
                actionWidget,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
