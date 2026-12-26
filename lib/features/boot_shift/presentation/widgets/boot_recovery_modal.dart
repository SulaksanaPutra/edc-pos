import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
import 'package:aegistill_mpos/features/boot_shift/application/boot_recovery_phase.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/boot_recovery_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/boot_recovery_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_elevation_result_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Canonical Screen 01C (Unresolved Payment Found) blocking recovery modal (`#53`).
///
/// Enforces `PopScope(canPop: false)` and `barrierDismissible: false` via
/// [AegisModalSheet] with `isBlocking: true`.
class BootRecoveryModal extends StatelessWidget {
  const BootRecoveryModal({
    required this.onAcknowledgeAndContinue,
    required this.onRequestSupervisorBypass,
    super.key,
  });

  final VoidCallback onAcknowledgeAndContinue;
  final Future<SupervisorElevationResult?> Function(BuildContext context) onRequestSupervisorBypass;

  static Future<void> show({
    required BuildContext context,
    required BootRecoveryCubit cubit,
    required VoidCallback onAcknowledgeAndContinue,
    required Future<SupervisorElevationResult?> Function(BuildContext context)
    onRequestSupervisorBypass,
  }) {
    return AegisModalSheet.show<void>(
      context: context,
      isBlocking: true,
      showCloseButton: false,
      padding: EdgeInsets.zero,
      child: BlocProvider<BootRecoveryCubit>.value(
        value: cubit,
        child: BootRecoveryModal(
          onAcknowledgeAndContinue: onAcknowledgeAndContinue,
          onRequestSupervisorBypass: onRequestSupervisorBypass,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BootRecoveryCubit, BootRecoveryState>(
      builder: (context, state) {
        final cubit = context.read<BootRecoveryCubit>();
        final leg = state.activeLeg;
        final isInquiring = state.phase == BootRecoveryPhase.inquiring;

        return AegisModalSheet(
          isBlocking: true,
          showCloseButton: false,
          title: 'Unresolved Payment Found',
          leading: const AegisIconBadge(
            icon: Icons.warning_amber_rounded,
            tone: AegisIconBadgeTone.warningSoft,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'A previous payment did not finish before shutdown. Reconcile status before opening a shift.',
                  style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
                ),
                const SizedBox(height: AegisSpacing.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AegisStatusPill(
                    key: const ValueKey<String>('boot-recovery-status-pill'),
                    label: _pillLabelForPhase(state.phase),
                    tone: _pillToneForPhase(state.phase),
                    isLive: isInquiring,
                  ),
                ),
                const SizedBox(height: AegisSpacing.md),
                AegisInsetContainer(
                  hasBorder: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _MetadataRow(
                        label: 'Transaction Amount',
                        valueWidget: leg != null
                            ? AegisCurrencyText(
                                key: const ValueKey<String>('boot-recovery-amount'),
                                amountMinor: leg.amountMinor,
                                style: AegisTypography.labelLg,
                              )
                            : const Text('Cleared', style: AegisTypography.labelLg),
                      ),
                      const Divider(height: AegisSpacing.md, color: AegisColors.outlineVariant),
                      _MetadataRow(
                        label: 'Timestamp',
                        valueWidget: Text(
                          leg != null ? _formatServerTimestamp(leg.createdAtServerMs) : 'N/A',
                          style: AegisTypography.monoSm,
                        ),
                      ),
                      const Divider(height: AegisSpacing.md, color: AegisColors.outlineVariant),
                      _MetadataRow(
                        label: 'Internal Reference',
                        valueWidget: Text(
                          leg != null ? (leg.edcReference ?? leg.idempotencyKey) : 'N/A',
                          style: AegisTypography.monoSm,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Divider(height: AegisSpacing.md, color: AegisColors.outlineVariant),
                      _MetadataRow(
                        label: 'Terminal ID',
                        valueWidget: Text(state.terminalId, style: AegisTypography.monoSm),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AegisSpacing.md),
                AegisCalloutBanner(
                  title: state.errorMessage != null ? 'Inquiry Delayed' : 'Recovery Status',
                  tone: state.errorMessage != null
                      ? AegisCalloutTone.warning
                      : AegisCalloutTone.info,
                  message: state.errorMessage ?? state.statusMessage,
                ),
                const SizedBox(height: AegisSpacing.md),
                if (!state.canAcknowledge) ...<Widget>[
                  AegisSecondaryButton(
                    key: const ValueKey<String>('boot-recovery-retry-btn'),
                    label: isInquiring ? 'Checking Gateway Status...' : 'Reconcile Payment Status',
                    isExpanded: true,
                    isLoading: isInquiring,
                    isEnabled: !isInquiring && leg != null,
                    onPressed: isInquiring ? null : cubit.reconcileActiveLeg,
                  ),
                  const SizedBox(height: AegisSpacing.sm),
                ],
                AegisPrimaryButton(
                  key: const ValueKey<String>('boot-recovery-acknowledge-btn'),
                  label: 'Acknowledge & Continue',
                  isEnabled: state.canAcknowledge,
                  enableTapGuard: false,
                  onPressed: state.canAcknowledge ? onAcknowledgeAndContinue : null,
                ),
                const SizedBox(height: AegisSpacing.xs),
                TextButton(
                  key: const ValueKey<String>('boot-recovery-bypass-btn'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: AegisColors.onWarningContainer,
                    disabledForegroundColor: AegisColors.onSurfaceVariant,
                  ),
                  onPressed: state.canBypass
                      ? () async {
                          final result = await onRequestSupervisorBypass(context);
                          if (result != null && context.mounted) {
                            await cubit.confirmSupervisorBypass(result);
                          }
                        }
                      : null,
                  child: Text(
                    state.canBypass
                        ? 'Supervisor Exception Bypass'
                        : 'Supervisor Exception Bypass (${state.bypassRemainingSeconds}s)',
                    style: AegisTypography.labelLg,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _pillLabelForPhase(BootRecoveryPhase phase) {
    return switch (phase) {
      BootRecoveryPhase.idle || BootRecoveryPhase.scanning => 'Scanning WAL',
      BootRecoveryPhase.unresolved => 'Action Required',
      BootRecoveryPhase.inquiring => 'Inquiring Gateway',
      BootRecoveryPhase.resolved => 'Reconciled',
      BootRecoveryPhase.bypassed => 'Deferred to Exceptions',
      BootRecoveryPhase.inquiryFailed => 'Inquiry Failed',
    };
  }

  static AegisStatusTone _pillToneForPhase(BootRecoveryPhase phase) {
    return switch (phase) {
      BootRecoveryPhase.idle || BootRecoveryPhase.scanning => AegisStatusTone.info,
      BootRecoveryPhase.unresolved => AegisStatusTone.warning,
      BootRecoveryPhase.inquiring => AegisStatusTone.info,
      BootRecoveryPhase.resolved => AegisStatusTone.ready,
      BootRecoveryPhase.bypassed => AegisStatusTone.warning,
      BootRecoveryPhase.inquiryFailed => AegisStatusTone.critical,
    };
  }

  static String _formatServerTimestamp(int epochMs) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true);
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm:$ss UTC';
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({required this.label, required this.valueWidget});

  final String label;
  final Widget valueWidget;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(label, style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface)),
        const SizedBox(width: AegisSpacing.sm),
        Flexible(child: valueWidget),
      ],
    );
  }
}
