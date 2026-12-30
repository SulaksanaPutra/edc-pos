import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';

class PosEmptyState extends StatelessWidget {
  const PosEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.idleNudge = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final bool idleNudge;

  @override
  Widget build(BuildContext context) {
    final trailingAction = action;
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Center(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                PosIconBadge(
                  icon: icon,
                  tone: IconBadgeTone.neutralSubtle,
                  size: IconBadgeSize.xl,
                  shape: IconBadgeShape.circle,
                  animate: true,
                  idleNudge: idleNudge,
                ),
                const SizedBox(height: Spacing.md),
                Text(title, style: PosTypography.titleMd, textAlign: TextAlign.center),
                const SizedBox(height: Spacing.xs),
                Text(
                  message,
                  style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                if (trailingAction != null) ...<Widget>[
                  const SizedBox(height: Spacing.md),
                  trailingAction,
                ],
              ],
            ),
          ),
        );
        if (!constraints.hasBoundedHeight) {
          return content;
        }
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: content,
          ),
        );
      },
    );
  }
}
