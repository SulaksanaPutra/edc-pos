import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:flutter/material.dart';

/// Canonical Screen 04C Offline Payment Queue Modal (`#70`).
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
    return AegisModalSheet(
      maxWidth: 580,
      title: 'Offline Payment Queue',
      onClose: widget.onClose,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: AegisInsetContainer(
                    hasBorder: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Waiting to Sync',
                          style: AegisTypography.labelMd.copyWith(
                            color: AegisColors.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AegisSpacing.xs),
                        Text(
                          '${widget.queuedCount} / 10',
                          key: const ValueKey<String>('offline-kpi-count'),
                          style: AegisTypography.headlineMd.copyWith(
                            color: AegisColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AegisSpacing.sm),
                Expanded(
                  child: AegisInsetContainer(
                    hasBorder: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Total Amount',
                          style: AegisTypography.labelMd.copyWith(
                            color: AegisColors.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AegisSpacing.xs),
                        AegisCurrencyText(
                          key: const ValueKey<String>('offline-kpi-exposure'),
                          amountMinor: widget.aggregateExposureMinor,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AegisTypography.headlineMd.copyWith(
                            color: AegisColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AegisSpacing.md),
            ValueListenableBuilder<bool>(
              valueListenable: _showDeclinedTab,
              builder: (context, showDeclined, _) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: AegisSecondaryButton(
                            key: const ValueKey<String>('offline-tab-all-queued'),
                            label: 'Queued (${widget.queuedCount})',
                            onPressed: () => _showDeclinedTab.value = false,
                          ),
                        ),
                        const SizedBox(width: AegisSpacing.sm),
                        Expanded(
                          child: AegisSecondaryButton(
                            key: const ValueKey<String>('offline-tab-declined'),
                            label: 'Declined (${widget.declinedCount})',
                            onPressed: () => _showDeclinedTab.value = true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AegisSpacing.md),
                    if (showDeclined)
                      AegisCalloutBanner(
                        key: const ValueKey<String>('offline-declined-summary'),
                        tone: widget.declinedCount > 0
                            ? AegisCalloutTone.warning
                            : AegisCalloutTone.success,
                        title: widget.declinedCount > 0
                            ? widget.declinedCount == 1
                                  ? '1 Declined Payment Needs Review'
                                  : '${widget.declinedCount} Declined Payments Need Review'
                            : 'No Declined Payments',
                        message: widget.declinedCount > 0
                            ? 'Ask a supervisor to review declined payments.'
                            : 'All synced payments went through.',
                      )
                    else
                      AegisInsetContainer(
                        hasBorder: true,
                        child: Text(
                          widget.queuedCount > 0
                              ? widget.queuedCount == 1
                                    ? '1 payment waiting to sync. It expires after 4 hours.'
                                    : '${widget.queuedCount} payments waiting to sync. '
                                          'They expire after 4 hours.'
                              : 'No payments waiting to sync.',
                          key: const ValueKey<String>('offline-queued-summary'),
                          style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AegisSpacing.md),
            AegisPrimaryButton(
              key: const ValueKey<String>('offline-sync-now-btn'),
              label: widget.isOnline ? 'Sync Now' : 'Offline',
              onPressed: widget.isOnline && widget.queuedCount > 0 ? widget.onSyncNow : null,
            ),
          ],
        ),
      ),
    );
  }
}
