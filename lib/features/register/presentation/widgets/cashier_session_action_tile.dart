import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';

class CashierSessionActionTile extends StatelessWidget {
  const CashierSessionActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return PosPressable(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: Spacing.xs),
          child: Row(
            children: <Widget>[
              Icon(icon, size: PosIconSize.lg, color: PosColors.onSurface),
              const SizedBox(width: Spacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                ),
              ),
              if (badgeCount > 0) ...<Widget>[
                const SizedBox(width: Spacing.xs),
                PosCountBadge(
                  key: const ValueKey<String>('supervisor-exception-badge'),
                  label: context.strings.register.openCount(badgeCount),
                  tone: CountBadgeTone.criticalSolid,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
