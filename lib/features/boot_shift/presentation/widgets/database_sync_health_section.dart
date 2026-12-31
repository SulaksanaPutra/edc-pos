import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/boot_shift_strings.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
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

  String _transportLabel(BootShiftStrings strings, RealtimeSyncStatus status) {
    return switch (status.transport) {
      RealtimeSyncTransport.sse => strings.live,
      RealtimeSyncTransport.polling => strings.autoCheck(status.pollIntervalSeconds),
      RealtimeSyncTransport.offline => strings.offlineTransport,
      RealtimeSyncTransport.idle => strings.standby,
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
        final transportLabel = _transportLabel(context.strings.bootShift, status);
        final transportColor = _transportColor(status);
        final lastError = status.lastError;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            PosSettingsGroup(
              header: context.strings.bootShift.databaseSync,
              useSubtleSurface: true,
              children: <Widget>[
                KeyValueRow(
                  label: context.strings.bootShift.connectionType,
                  leadingIcon: LucideIcons.refreshCw,
                  leadingIconColor: transportColor,
                  semanticLabel: '${context.strings.bootShift.connectionType}: $transportLabel',
                  trailing: Text(
                    transportLabel,
                    style: PosTypography.labelSm.copyWith(color: transportColor),
                  ),
                ),
                KeyValueRow(
                  label: context.strings.bootShift.syncStatus,
                  leadingIcon: LucideIcons.cloudCheck,
                  semanticLabel:
                      '${context.strings.bootShift.syncStatus}: ${context.strings.bootShift.syncCompleted(status.syncCount)}',
                  trailing: status.isSyncing
                      ? const PosAnimatedIcon(
                          LucideIcons.loaderCircle,
                          size: PosIconSize.sm,
                          color: PosColors.primary,
                          loop: true,
                        )
                      : Text(
                          context.strings.bootShift.syncedCount(status.syncCount),
                          style: PosTypography.labelSm.copyWith(color: PosColors.onSurfaceVariant),
                        ),
                ),
              ],
            ),
            if (lastError != null) ...<Widget>[
              const SizedBox(height: Spacing.xs),
              Text(
                context.strings.bootShift.serverUnreachable,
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
                    label: context.strings.bootShift.syncNow,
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
                    label: context.strings.bootShift.resetData,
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
