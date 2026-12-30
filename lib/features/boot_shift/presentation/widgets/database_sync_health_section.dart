import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/pos_destructive_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_settings_group.dart';
import 'package:pos/ports/master_data_sync_port.dart';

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
      RealtimeSyncTransport.sse => PosColors.onSuccessContainer,
      RealtimeSyncTransport.polling => PosColors.primary,
      RealtimeSyncTransport.offline => PosColors.onSurfaceVariant,
      RealtimeSyncTransport.idle => PosColors.onSurfaceVariant,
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
            PosSettingsGroup(
              header: 'Database & Realtime Sync',
              useSubtleSurface: true,
              children: <Widget>[
                KeyValueRow(
                  label: 'Realtime Transport',
                  leadingIcon: LucideIcons.refreshCw,
                  leadingIconColor: transportColor,
                  semanticLabel: 'Realtime Transport: $transportLabel',
                  trailing: Text(
                    transportLabel,
                    style: PosTypography.labelSm.copyWith(color: transportColor),
                  ),
                ),
                KeyValueRow(
                  label: 'Sync Status',
                  leadingIcon: LucideIcons.cloudCheck,
                  semanticLabel: 'Sync Status: ${status.syncCount} completed',
                  trailing: status.isSyncing
                      ? const PosAnimatedIcon(
                          LucideIcons.loaderCircle,
                          size: PosIconSize.sm,
                          color: PosColors.primary,
                          loop: true,
                        )
                      : Text(
                          '${status.syncCount} synced',
                          style: PosTypography.labelSm.copyWith(color: PosColors.onSurfaceVariant),
                        ),
                ),
              ],
            ),
            if (lastError != null) ...<Widget>[
              const SizedBox(height: Spacing.xs),
              Text(
                lastError,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: PosTypography.labelSm.copyWith(color: PosColors.onWarningContainer),
              ),
            ],
            const SizedBox(height: Spacing.sm),
            Row(
              children: <Widget>[
                Expanded(
                  child: PosSecondaryButton(
                    key: const ValueKey<String>('health-sync-now-button'),
                    label: 'Sync Now',
                    leadingIcon: LucideIcons.refreshCw,
                    isLoading: status.isSyncing,
                    isExpanded: true,
                    onPressed: isBusy ? null : onSyncNow,
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: PosDestructiveButton(
                    key: const ValueKey<String>('health-hard-repopulate-button'),
                    label: 'Hard Repopulate',
                    variant: DestructiveVariant.outlined,
                    leadingIcon: LucideIcons.database,
                    isLoading: isHardRepopulating,
                    isExpanded: true,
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
