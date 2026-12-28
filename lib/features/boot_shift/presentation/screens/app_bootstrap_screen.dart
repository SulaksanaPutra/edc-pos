import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/status_pill.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
import 'package:pos/features/boot_shift/presentation/bloc/app_bootstrap_cubit.dart';
import 'package:pos/features/boot_shift/presentation/bloc/app_bootstrap_state.dart';
import 'package:pos/ports/master_data_sync_port.dart';

class AppBootstrapScreen extends StatelessWidget {
  const AppBootstrapScreen({
    required this.environmentLabel,
    required this.onBootstrapReady,
    super.key,
  });

  final String environmentLabel;
  final VoidCallback onBootstrapReady;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AppBootstrapCubit, AppBootstrapState>(
      listenWhen: (previous, current) => !previous.isReady && current.isReady,
      listener: (context, state) {
        onBootstrapReady();
      },
      builder: (context, state) {
        final cubit = context.read<AppBootstrapCubit>();
        final progressValue = state.totalSteps <= 0
            ? 0.0
            : (state.completedSteps / state.totalSteps).clamp(0.0, 1.0);
        final errorMessage = state.errorMessage;

        return Scaffold(
          backgroundColor: PosColors.surfaceSubtle,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Spacing.xl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: SurfaceCard(
                    padding: const EdgeInsets.all(Spacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text('POS', style: PosTypography.headlineLg),
                                  Text(
                                    'Terminal Provisioning & Sync',
                                    style: PosTypography.bodyMd.copyWith(
                                      color: PosColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusPill(label: environmentLabel),
                          ],
                        ),
                        const SizedBox(height: Spacing.xl),
                        LinearProgressIndicator(
                          key: const ValueKey<String>('bootstrap-progress-bar'),
                          value: state.isInProgress ? progressValue : 1.0,
                          minHeight: 6,
                          backgroundColor: PosColors.surfaceSubtle,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            state.canContinueOffline ? PosColors.warning : PosColors.primary,
                          ),
                        ),
                        const SizedBox(height: Spacing.md),
                        Text(
                          _friendlyStatusMessage(state.message),
                          key: const ValueKey<String>('bootstrap-status-message'),
                          style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                        ),
                        const SizedBox(height: Spacing.lg),
                        _BootstrapStepRow(
                          label: 'Encrypted SQLite & WAL Journal',
                          isDone: state.completedSteps >= 2,
                          isActive: state.stage == SyncStage.openingDatabase,
                        ),
                        const SizedBox(height: Spacing.sm),
                        _BootstrapStepRow(
                          label: 'Terminal Configuration API',
                          isDone: state.completedSteps >= 3,
                          isActive: state.stage == SyncStage.fetchingTerminalConfig,
                        ),
                        const SizedBox(height: Spacing.sm),
                        _BootstrapStepRow(
                          label: 'Active Operators Directory',
                          isDone: state.completedSteps >= 4,
                          isActive: state.stage == SyncStage.fetchingOperators,
                        ),
                        const SizedBox(height: Spacing.sm),
                        _BootstrapStepRow(
                          label: 'Product Catalog & SQLite Provisioning',
                          isDone: state.stage == SyncStage.completed || state.isReady,
                          isActive:
                              state.stage == SyncStage.fetchingCatalog ||
                              state.stage == SyncStage.provisioningSqlite,
                        ),
                        if (errorMessage != null) ...<Widget>[
                          const SizedBox(height: Spacing.lg),
                          () {
                            final (warningTitle, warningMessage) = _friendlySyncWarning(
                              errorMessage,
                            );
                            return CalloutBanner(
                              tone: CalloutTone.warning,
                              title: warningTitle,
                              message: warningMessage,
                            );
                          }(),
                        ],
                        if (state.canContinueOffline) ...<Widget>[
                          const SizedBox(height: Spacing.lg),
                          PrimaryButton(
                            key: const ValueKey<String>('bootstrap-retry-button'),
                            label: 'Retry Sync',
                            onPressed: () => unawaited(cubit.startBootstrap()),
                          ),
                          const SizedBox(height: Spacing.sm),
                          SecondaryButton(
                            key: const ValueKey<String>('bootstrap-continue-offline-button'),
                            label: 'Continue Offline',
                            isExpanded: true,
                            onPressed: cubit.continueOffline,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

String _friendlyStatusMessage(String rawMessage) {
  final normalized = rawMessage.toLowerCase();
  if (normalized.contains('bff') ||
      normalized.contains('endpoint') ||
      normalized.contains('master data') ||
      normalized.contains('504')) {
    return "Couldn't connect to the server.";
  }
  return rawMessage;
}

(String, String) _friendlySyncWarning(String rawError) {
  final normalized = rawError.toLowerCase();
  final isTimeout =
      normalized.contains('timeout') ||
      normalized.contains('timed out') ||
      normalized.contains('504');
  return (
    isTimeout ? 'Connection Timed Out' : 'Sync Unavailable',
    'Check your internet connection and try again, or continue working offline.',
  );
}

class _BootstrapStepRow extends StatelessWidget {
  const _BootstrapStepRow({required this.label, required this.isDone, required this.isActive});

  final String label;
  final bool isDone;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final leading = isDone
        ? const Icon(
            LucideIcons.circleCheck,
            size: PosIconSize.md,
            color: PosColors.onSuccessContainer,
          )
        : isActive
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(PosColors.primary),
            ),
          )
        : const Icon(LucideIcons.circle, size: PosIconSize.md, color: PosColors.outline);

    return Row(
      children: <Widget>[
        SizedBox(width: 22, child: Center(child: leading)),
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
