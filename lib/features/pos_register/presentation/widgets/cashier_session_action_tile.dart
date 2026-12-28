part of 'cashier_session_popover.dart';

class _SessionActionTile extends StatelessWidget {
  const _SessionActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
    this.badgeCount = 0,
    this.trailingBadgeLabel,
    this.trailingBadgeTone = AegisCountBadgeTone.neutral,
    this.trailingBadgeKey,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badgeCount;
  final String? trailingBadgeLabel;
  final AegisCountBadgeTone trailingBadgeTone;
  final Key? trailingBadgeKey;

  @override
  Widget build(BuildContext context) {
    final trailingLabel = trailingBadgeLabel;

    return InkWell(
      onTap: onTap,
      borderRadius: AegisRadii.controlRadius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AegisSpacing.sm,
            vertical: AegisSpacing.xs,
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 20, color: AegisColors.onSurface),
              const SizedBox(width: AegisSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                ),
              ),
              if (badgeCount > 0) ...<Widget>[
                const SizedBox(width: AegisSpacing.xs),
                AegisCountBadge(
                  key: const ValueKey<String>('supervisor-exception-badge'),
                  label: '$badgeCount open',
                  tone: AegisCountBadgeTone.criticalSolid,
                ),
              ] else if (trailingLabel != null) ...<Widget>[
                const SizedBox(width: AegisSpacing.xs),
                AegisCountBadge(
                  key: trailingBadgeKey,
                  label: trailingLabel,
                  tone: trailingBadgeTone,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
