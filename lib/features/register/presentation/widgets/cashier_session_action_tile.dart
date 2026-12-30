part of 'cashier_session_popover.dart';

class _SessionActionTile extends StatelessWidget {
  const _SessionActionTile({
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
      borderRadius: Radii.controlRadius,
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
                  label: '$badgeCount open',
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
