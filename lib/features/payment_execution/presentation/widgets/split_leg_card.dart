part of 'split_tender_orchestrator_modal.dart';

class _SplitLegCard extends StatelessWidget {
  const _SplitLegCard({
    required this.leg,
    required this.title,
    required this.isUnavailable,
    required this.onRemove,
  });

  final StagedTenderLeg leg;
  final String title;
  final bool isUnavailable;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return InsetContainer(
      hasBorder: true,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  isUnavailable ? '$title · Unavailable' : title,
                  style: PosTypography.labelMd.copyWith(
                    color: isUnavailable
                        ? PosColors.onWarningContainer
                        : PosColors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Spacing.xs),
                CurrencyText(
                  key: ValueKey<String>('leg-amount-${leg.id}'),
                  amountMinor: leg.amountMinor,
                  style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                ),
              ],
            ),
          ),
          IconButton(
            key: ValueKey<String>('remove-leg-${leg.id}'),
            tooltip: 'Remove $title',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: onRemove,
            icon: const Icon(LucideIcons.trash2, color: PosColors.onSurface),
          ),
        ],
      ),
    );
  }
}
