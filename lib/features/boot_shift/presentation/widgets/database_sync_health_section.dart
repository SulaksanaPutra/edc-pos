import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_destructive_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_settings_group.dart';
import 'package:aegistill_mpos/ports/master_data_sync_port.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Live Database & Realtime Sync section embedded in `TerminalHealthModal`.
class DatabaseSyncHealthSection extends StatelessWidget {
  const DatabaseSyncHealthSection({
    required this.statusListenable,
    required this.onSyncNow,
    required this.onHardRepopulateSqlite,
    this.isHardRepopulating = false,
    super.key,
  });

  final ValueListenable<RealtimeSyncStatus> statusListenable;
  final VoidCallback onSyncNow;
  final VoidCallback onHardRepopulateSqlite;
  final bool isHardRepopulating;

  String _transportLabel(RealtimeSyncStatus status) {
    return switch (status.transport) {
      RealtimeSyncTransport.sse => 'SSE Live',
      RealtimeSyncTransport.polling => 'Auto-Poll (${status.pollIntervalSeconds}s)',
      RealtimeSyncTransport.offline => 'Offline Sandbox',
      RealtimeSyncTransport.idle => 'Standby',
    };
  }

  Color _transportColor(RealtimeSyncStatus status) {
    return switch (status.transport) {
      RealtimeSyncTransport.sse => AegisColors.onSuccessContainer,
      RealtimeSyncTransport.polling => AegisColors.primary,
      RealtimeSyncTransport.offline => AegisColors.onSurfaceVariant,
      RealtimeSyncTransport.idle => AegisColors.onSurfaceVariant,
    };
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RealtimeSyncStatus>(
      valueListenable: statusListenable,
      builder: (context, status, _) {
        final isBusy = status.isSyncing || isHardRepopulating;
        final transportLabel = _transportLabel(status);
        final transportColor = _transportColor(status);
        final lastError = status.lastError;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AegisSettingsGroup(
              header: 'Database & Realtime Sync',
              useSubtleSurface: true,
              children: <Widget>[
                AegisKeyValueRow(
                  label: 'Realtime Transport',
                  leadingIcon: Icons.sync_rounded,
                  leadingIconColor: transportColor,
                  semanticLabel: 'Realtime Transport: $transportLabel',
                  trailing: Text(
                    transportLabel,
                    style: AegisTypography.labelSm.copyWith(color: transportColor),
                  ),
                ),
                AegisKeyValueRow(
                  label: 'Sync Status',
                  leadingIcon: Icons.cloud_done_outlined,
                  semanticLabel: 'Sync Status: ${status.syncCount} completed',
                  trailing: status.isSyncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(AegisColors.primary),
                          ),
                        )
                      : Text(
                          '${status.syncCount} synced',
                          style: AegisTypography.labelSm.copyWith(
                            color: AegisColors.onSurfaceVariant,
                          ),
                        ),
                ),
              ],
            ),
            if (lastError != null) ...<Widget>[
              const SizedBox(height: AegisSpacing.xs),
              Text(
                lastError,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AegisTypography.labelSm.copyWith(color: AegisColors.onWarningContainer),
              ),
            ],
            const SizedBox(height: AegisSpacing.sm),
            Row(
              children: <Widget>[
                Expanded(
                  child: AegisSecondaryButton(
                    key: const ValueKey<String>('health-sync-now-button'),
                    label: 'Sync Now',
                    leadingIcon: Icons.sync_rounded,
                    isLoading: status.isSyncing,
                    isExpanded: true,
                    onPressed: isBusy ? null : onSyncNow,
                  ),
                ),
                const SizedBox(width: AegisSpacing.sm),
                Expanded(
                  child: AegisDestructiveButton(
                    key: const ValueKey<String>('health-hard-repopulate-button'),
                    label: 'Hard Repopulate',
                    isLoading: isHardRepopulating,
                    onPressed: isBusy ? null : onHardRepopulateSqlite,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
