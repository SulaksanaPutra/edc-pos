import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';

class OfflineQueueModal extends StatefulWidget {
  const OfflineQueueModal({
    required this.queuedCount,
    required this.aggregateExposureMinor,
    required this.declinedCount,
    required this.isOnline,
    required this.onSyncNow,
    this.onClose,
    super.key,
  });

  final int queuedCount;
  final int aggregateExposureMinor;
  final int declinedCount;
  final bool isOnline;
  final VoidCallback onSyncNow;
  final VoidCallback? onClose;

  @override
  State<OfflineQueueModal> createState() => _OfflineQueueModalState();
}

class _OfflineQueueModalState extends State<OfflineQueueModal> {
  final ValueNotifier<bool> _showDeclinedTab = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _showDeclinedTab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PosModalSheet(
      maxWidth: 580,
      title: 'Offline Payment Queue',
      onClose: widget.onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: PosInsetContainer(
                  hasBorder: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Waiting to Sync',
                        style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: Spacing.xs),
                      Text(
                        '${widget.queuedCount} / 10',
                        key: const ValueKey<String>('offline-kpi-count'),
                        style: PosTypography.headlineMd.copyWith(color: PosColors.onSurface),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: Spacing.sm),
              Expanded(
                child: PosInsetContainer(
                  hasBorder: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Total Amount',
                        style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: Spacing.xs),
                      PosCurrencyText(
                        key: const ValueKey<String>('offline-kpi-exposure'),
                        amountMinor: widget.aggregateExposureMinor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PosTypography.headlineMd.copyWith(color: PosColors.onSurface),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.md),
          ValueListenableBuilder<bool>(
            valueListenable: _showDeclinedTab,
            builder: (context, showDeclined, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: PosSecondaryButton(
                          key: const ValueKey<String>('offline-tab-all-queued'),
                          label: 'Queued (${widget.queuedCount})',
                          onPressed: () => _showDeclinedTab.value = false,
                        ),
                      ),
                      const SizedBox(width: Spacing.sm),
                      Expanded(
                        child: PosSecondaryButton(
                          key: const ValueKey<String>('offline-tab-declined'),
                          label: 'Declined (${widget.declinedCount})',
                          onPressed: () => _showDeclinedTab.value = true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.md),
                  PosSmoothStepSwitcher(
                    child: showDeclined
                        ? PosCalloutBanner(
                            key: const ValueKey<String>('offline-declined-summary'),
                            tone: widget.declinedCount > 0
                                ? CalloutTone.warning
                                : CalloutTone.success,
                            title: widget.declinedCount > 0
                                ? widget.declinedCount == 1
                                      ? '1 Declined Payment Needs Review'
                                      : '${widget.declinedCount} Declined Payments Need Review'
                                : 'No Declined Payments',
                            message: widget.declinedCount > 0
                                ? 'Ask a supervisor to review declined payments.'
                                : 'All synced payments went through.',
                          )
                        : PosInsetContainer(
                            key: const ValueKey<String>('offline-queued-panel'),
                            hasBorder: true,
                            child: Text(
                              widget.queuedCount > 0
                                  ? widget.queuedCount == 1
                                        ? '1 payment waiting to sync. It expires after 4 hours.'
                                        : '${widget.queuedCount} payments waiting to sync. '
                                              'They expire after 4 hours.'
                                  : 'No payments waiting to sync.',
                              key: const ValueKey<String>('offline-queued-summary'),
                              style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                            ),
                          ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: Spacing.md),
          PosPrimaryButton(
            key: const ValueKey<String>('offline-sync-now-btn'),
            label: widget.isOnline ? 'Sync Now' : 'Offline',
            onPressed: widget.isOnline && widget.queuedCount > 0 ? widget.onSyncNow : null,
          ),
        ],
      ),
    );
  }
}
