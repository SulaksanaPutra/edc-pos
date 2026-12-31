import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/copy/sync_stage_labels.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/ports/master_data_sync_port.dart';

class SqliteReprovisionProgressDialog extends StatelessWidget {
  const SqliteReprovisionProgressDialog({required this.progressStream, this.title, super.key});

  final Stream<SyncProgressSnapshot> progressStream;
  final String? title;

  static Future<SyncResult> runWithProgress({
    required BuildContext context,
    required MasterDataSyncPort masterDataSync,
    required Future<SyncResult> Function() action,
    String? title,
  }) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    unawaited(
      PosModalSheet.present<void>(
        context: context,
        isBlocking: true,
        builder: (_) => SqliteReprovisionProgressDialog(
          progressStream: masterDataSync.progressStream,
          title: title,
        ),
      ),
    );
    try {
      return await action();
    } finally {
      if (navigator.canPop()) {
        navigator.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const initialSnapshot = SyncProgressSnapshot(
      stage: SyncStage.fetchingTerminalConfig,
      message: '',
      completedSteps: 1,
      totalSteps: 5,
    );

    return PosModalSheet(
      key: const ValueKey<String>('sqlite-reprovision-dialog'),
      isBlocking: true,
      showCloseButton: false,
      maxWidth: 420,
      child: StreamBuilder<SyncProgressSnapshot>(
        stream: progressStream,
        initialData: initialSnapshot,
        builder: (context, asyncSnapshot) {
          final snapshot = asyncSnapshot.data ?? initialSnapshot;
          final progress = snapshot.totalSteps <= 0
              ? null
              : (snapshot.completedSteps / snapshot.totalSteps).clamp(0.0, 1.0);

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const PosAnimatedIcon(
                    LucideIcons.loaderCircle,
                    color: PosColors.primary,
                    loop: true,
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Text(
                      title ?? context.strings.bootShift.resettingData,
                      style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Spacing.lg),
              LinearProgressIndicator(
                key: const ValueKey<String>('reprovision-progress-bar'),
                value: progress,
                minHeight: 6,
                backgroundColor: PosColors.surfaceSubtle,
                valueColor: const AlwaysStoppedAnimation<Color>(PosColors.primary),
              ),
              const SizedBox(height: Spacing.md),
              Text(
                context.strings.bootShift.syncStage(
                  snapshot.stage,
                  items: snapshot.catalogItemCount,
                  operators: snapshot.operatorCount,
                ),
                key: const ValueKey<String>('reprovision-status-message'),
                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
              ),
              const SizedBox(height: Spacing.lg),
              _ReprovisionStepRow(
                label: context.strings.bootShift.stepSettings,
                isDone: snapshot.completedSteps >= 3,
                isActive: snapshot.stage == SyncStage.fetchingTerminalConfig,
              ),
              const SizedBox(height: Spacing.xs),
              _ReprovisionStepRow(
                label: context.strings.bootShift.stepOperators,
                isDone: snapshot.completedSteps >= 4,
                isActive: snapshot.stage == SyncStage.fetchingOperators,
              ),
              const SizedBox(height: Spacing.xs),
              _ReprovisionStepRow(
                label: context.strings.bootShift.stepCatalog,
                isDone: snapshot.completedSteps >= 5,
                isActive: snapshot.stage == SyncStage.fetchingCatalog,
              ),
              const SizedBox(height: Spacing.xs),
              _ReprovisionStepRow(
                label: context.strings.bootShift.stepSave,
                isDone: snapshot.stage == SyncStage.completed,
                isActive: snapshot.stage == SyncStage.provisioningSqlite,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReprovisionStepRow extends StatelessWidget {
  const _ReprovisionStepRow({required this.label, required this.isDone, required this.isActive});

  final String label;
  final bool isDone;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final leading = isDone
        ? const PosAnimatedIcon(
            LucideIcons.circleCheck,
            size: PosIconSize.sm,
            color: PosColors.onSuccessContainer,
          )
        : isActive
        ? const PosAnimatedIcon(
            LucideIcons.loaderCircle,
            size: PosIconSize.xs,
            color: PosColors.primary,
            loop: true,
          )
        : const Icon(LucideIcons.circle, size: PosIconSize.sm, color: PosColors.outline);

    return Row(
      children: <Widget>[
        SizedBox(width: 20, child: Center(child: leading)),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Text(
            label,
            style: PosTypography.bodyMd.copyWith(
              color: isDone || isActive ? PosColors.onSurface : PosColors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
