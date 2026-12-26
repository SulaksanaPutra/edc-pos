import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:flutter/material.dart';

/// Canonical centered empty-state placeholder with a subtle circular icon badge,
/// title, supporting message, and optional recovery action.
class AegisEmptyState extends StatelessWidget {
  const AegisEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final trailingAction = action;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AegisSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AegisIconBadge(
              icon: icon,
              tone: AegisIconBadgeTone.neutralSubtle,
              size: AegisIconBadgeSize.xl,
              shape: AegisIconBadgeShape.circle,
            ),
            const SizedBox(height: AegisSpacing.md),
            Text(title, style: AegisTypography.titleMd, textAlign: TextAlign.center),
            const SizedBox(height: AegisSpacing.xs),
            Text(
              message,
              style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            if (trailingAction != null) ...<Widget>[
              const SizedBox(height: AegisSpacing.md),
              trailingAction,
            ],
          ],
        ),
      ),
    );
  }
}
