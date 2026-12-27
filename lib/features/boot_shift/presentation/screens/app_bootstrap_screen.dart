import 'dart:async';

import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/app_bootstrap_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/app_bootstrap_state.dart';
import 'package:aegistill_mpos/ports/master_data_sync_port.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Initial full-screen loading view shown on app launch while fetching master
/// data from the BFF API and provisioning the local SQLite database.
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
          backgroundColor: AegisColors.surfaceSubtle,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AegisSpacing.xl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: AegisSurfaceCard(
                    padding: const EdgeInsets.all(AegisSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: AegisColors.primaryContainer,
                                borderRadius: AegisRadii.controlRadius,
                              ),
                              child: const Icon(
                                Icons.point_of_sale_rounded,
                                color: AegisColors.onPrimaryContainer,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: AegisSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text('AegisTill mPOS', style: AegisTypography.headlineLg),
                                  Text(
                                    'Terminal Provisioning & Sync',
                                    style: AegisTypography.bodyMd.copyWith(
                                      color: AegisColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AegisStatusPill(label: environmentLabel),
                          ],
                        ),
                        const SizedBox(height: AegisSpacing.xl),
                        LinearProgressIndicator(
                          key: const ValueKey<String>('bootstrap-progress-bar'),
                          value: state.isInProgress ? progressValue : 1.0,
                          minHeight: 6,
                          backgroundColor: AegisColors.surfaceSubtle,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            state.canContinueOffline ? AegisColors.warning : AegisColors.primary,
                          ),
                        ),
                        const SizedBox(height: AegisSpacing.md),
                        Text(
                          state.message,
                          key: const ValueKey<String>('bootstrap-status-message'),
                          style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                        ),
                        const SizedBox(height: AegisSpacing.lg),
                        _BootstrapStepRow(
                          label: 'Encrypted SQLite & WAL Journal',
                          isDone: state.completedSteps >= 2,
                          isActive: state.stage == SyncStage.openingDatabase,
                        ),
                        const SizedBox(height: AegisSpacing.sm),
                        _BootstrapStepRow(
                          label: 'Terminal Configuration API',
                          isDone: state.completedSteps >= 3,
                          isActive: state.stage == SyncStage.fetchingTerminalConfig,
                        ),
                        const SizedBox(height: AegisSpacing.sm),
                        _BootstrapStepRow(
                          label: 'Active Operators Directory',
                          isDone: state.completedSteps >= 4,
                          isActive: state.stage == SyncStage.fetchingOperators,
                        ),
                        const SizedBox(height: AegisSpacing.sm),
                        _BootstrapStepRow(
                          label: 'Product Catalog & SQLite Provisioning',
                          isDone: state.stage == SyncStage.completed || state.isReady,
                          isActive:
                              state.stage == SyncStage.fetchingCatalog ||
                              state.stage == SyncStage.provisioningSqlite,
                        ),
                        if (errorMessage != null) ...<Widget>[
                          const SizedBox(height: AegisSpacing.lg),
                          AegisCalloutBanner(
                            tone: AegisCalloutTone.warning,
                            title: 'Sync Warning',
                            message: errorMessage,
                          ),
                        ],
                        if (state.canContinueOffline) ...<Widget>[
                          const SizedBox(height: AegisSpacing.lg),
                          AegisPrimaryButton(
                            key: const ValueKey<String>('bootstrap-retry-button'),
                            label: 'Retry API Sync',
                            onPressed: () => unawaited(cubit.startBootstrap()),
                          ),
                          const SizedBox(height: AegisSpacing.sm),
                          AegisSecondaryButton(
                            key: const ValueKey<String>('bootstrap-continue-offline-button'),
                            label: 'Continue with Local SQLite',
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

class _BootstrapStepRow extends StatelessWidget {
  const _BootstrapStepRow({required this.label, required this.isDone, required this.isActive});

  final String label;
  final bool isDone;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final leading = isDone
        ? const Icon(Icons.check_circle_rounded, size: 18, color: AegisColors.onSuccessContainer)
        : isActive
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AegisColors.primary),
            ),
          )
        : const Icon(Icons.radio_button_unchecked, size: 18, color: AegisColors.outline);

    return Row(
      children: <Widget>[
        SizedBox(width: 22, child: Center(child: leading)),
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
