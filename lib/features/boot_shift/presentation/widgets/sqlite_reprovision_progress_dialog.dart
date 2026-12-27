import 'dart:async';

import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/ports/master_data_sync_port.dart';
import 'package:flutter/material.dart';

/// Non-dismissible live progress modal displayed while reseeding or hard
/// repopulating the local SQLite database from the BFF API.
class SqliteReprovisionProgressDialog extends StatelessWidget {
  const SqliteReprovisionProgressDialog({
    required this.progressStream,
    this.title = 'Reprovisioning SQLite Database',
    super.key,
  });

  final Stream<SyncProgressSnapshot> progressStream;
  final String title;

  /// Presents [SqliteReprovisionProgressDialog] while [action] executes and
  /// closes the dialog automatically once [action] completes or throws.
  static Future<SyncResult> runWithProgress({
    required BuildContext context,
    required MasterDataSyncPort masterDataSync,
    required Future<SyncResult> Function() action,
    String title = 'Reprovisioning SQLite Database',
  }) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: AegisColors.scrim,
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
      message: 'Fetching fresh master data from BFF API...',
      completedSteps: 1,
      totalSteps: 5,
    );

    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AegisSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: StreamBuilder<SyncProgressSnapshot>(
            stream: progressStream,
            initialData: initialSnapshot,
            builder: (context, asyncSnapshot) {
              final snapshot = asyncSnapshot.data ?? initialSnapshot;
              final progress = snapshot.totalSteps <= 0
                  ? null
                  : (snapshot.completedSteps / snapshot.totalSteps).clamp(0.0, 1.0);

              return AegisSurfaceCard(
                key: const ValueKey<String>('sqlite-reprovision-dialog'),
                padding: const EdgeInsets.all(AegisSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(AegisColors.primary),
                          ),
                        ),
                        const SizedBox(width: AegisSpacing.md),
                        Expanded(
                          child: Text(
                            title,
                            style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AegisSpacing.lg),
                    LinearProgressIndicator(
                      key: const ValueKey<String>('reprovision-progress-bar'),
                      value: progress,
                      minHeight: 6,
                      backgroundColor: AegisColors.surfaceSubtle,
                      valueColor: const AlwaysStoppedAnimation<Color>(AegisColors.primary),
                    ),
                    const SizedBox(height: AegisSpacing.md),
                    Text(
                      snapshot.message,
                      key: const ValueKey<String>('reprovision-status-message'),
                      style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                    ),
                    const SizedBox(height: AegisSpacing.lg),
                    _ReprovisionStepRow(
                      label: 'Fetch Terminal Configuration',
                      isDone: snapshot.completedSteps >= 3,
                      isActive: snapshot.stage == SyncStage.fetchingTerminalConfig,
                    ),
                    const SizedBox(height: AegisSpacing.xs),
                    _ReprovisionStepRow(
                      label: 'Fetch Active Operators',
                      isDone: snapshot.completedSteps >= 4,
                      isActive: snapshot.stage == SyncStage.fetchingOperators,
                    ),
                    const SizedBox(height: AegisSpacing.xs),
                    _ReprovisionStepRow(
                      label: 'Fetch Product Catalog',
                      isDone: snapshot.completedSteps >= 5,
                      isActive: snapshot.stage == SyncStage.fetchingCatalog,
                    ),
                    const SizedBox(height: AegisSpacing.xs),
                    _ReprovisionStepRow(
                      label: 'Wipe & Repopulate SQLite Tables',
                      isDone: snapshot.stage == SyncStage.completed,
                      isActive: snapshot.stage == SyncStage.provisioningSqlite,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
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
        ? const Icon(Icons.check_circle_rounded, size: 16, color: AegisColors.onSuccessContainer)
        : isActive
        ? const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AegisColors.primary),
            ),
          )
        : const Icon(Icons.radio_button_unchecked, size: 16, color: AegisColors.outline);

    return Row(
      children: <Widget>[
        SizedBox(width: 20, child: Center(child: leading)),
        const SizedBox(width: AegisSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: AegisTypography.bodyMd.copyWith(
              color: isDone || isActive ? AegisColors.onSurface : AegisColors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
