import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/utils/date_time_formatter.dart';
import 'package:pos/features/boot_shift/application/boot_recovery_phase.dart';
import 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_result_state.dart';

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
    required BootRecoveryBloc bloc,
    required VoidCallback onAcknowledgeAndContinue,
    required Future<SupervisorElevationResult?> Function(BuildContext context)
    onRequestSupervisorBypass,
  }) {
    return ModalSheet.present<void>(
      context: context,
      isBlocking: true,
      builder: (_) => BlocProvider<BootRecoveryBloc>.value(
        value: bloc,
        child: BootRecoveryModal(
          onAcknowledgeAndContinue: onAcknowledgeAndContinue,
          onRequestSupervisorBypass: onRequestSupervisorBypass,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BootRecoveryBloc, BootRecoveryState>(
      builder: (context, state) {
        final bloc = context.read<BootRecoveryBloc>();
        final leg = state.activeLeg;
        final isInquiring = state.phase == BootRecoveryPhase.inquiring;

        return ModalSheet(
          isBlocking: true,
          showCloseButton: false,
          title: 'Unresolved Payment Found',
          leading: const IconBadge(
            icon: LucideIcons.triangleAlert,
            tone: IconBadgeTone.warningSoft,
            animate: true,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'A previous payment did not finish before shutdown. Reconcile status before opening a shift.',
                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
              ),
              const SizedBox(height: Spacing.md),
              InsetContainer(
                hasBorder: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _MetadataRow(
                      label: 'Transaction Amount',
                      valueWidget: leg != null
                          ? CurrencyText(
                              key: const ValueKey<String>('boot-recovery-amount'),
                              amountMinor: leg.amountMinor.minor,
                              style: PosTypography.labelLg,
                            )
                          : const Text('Cleared', style: PosTypography.labelLg),
                    ),
                    const Divider(height: Spacing.md, color: PosColors.outlineVariant),
                    _MetadataRow(
                      label: 'Timestamp',
                      valueWidget: Text(
                        leg != null
                            ? DateTimeFormatter.formatServerTimestamp(leg.createdAtServerMs)
                            : 'N/A',
                        style: PosTypography.monoSm,
                      ),
                    ),
                    const Divider(height: Spacing.md, color: PosColors.outlineVariant),
                    _MetadataRow(
                      label: 'Internal Reference',
                      valueWidget: Text(
                        leg != null ? (leg.edcReference ?? leg.idempotencyKey) : 'N/A',
                        style: PosTypography.monoSm,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Divider(height: Spacing.md, color: PosColors.outlineVariant),
                    _MetadataRow(
                      label: 'Terminal ID',
                      valueWidget: Text(state.terminalId, style: PosTypography.monoSm),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Spacing.md),
              CalloutBanner(
                title: state.errorMessage != null ? 'Inquiry Delayed' : 'Recovery Status',
                tone: state.errorMessage != null ? CalloutTone.warning : CalloutTone.info,
                message: state.errorMessage ?? state.statusMessage,
              ),
              const SizedBox(height: Spacing.md),
              if (!state.canAcknowledge) ...<Widget>[
                SecondaryButton(
                  key: const ValueKey<String>('boot-recovery-retry-btn'),
                  label: isInquiring ? 'Checking Gateway Status...' : 'Reconcile Payment Status',
                  isExpanded: true,
                  isLoading: isInquiring,
                  isEnabled: !isInquiring && leg != null,
                  onPressed: isInquiring
                      ? null
                      : () => bloc.add(const BootRecoveryLegReconciliationRequested()),
                ),
                const SizedBox(height: Spacing.sm),
              ],
              PrimaryButton(
                key: const ValueKey<String>('boot-recovery-acknowledge-btn'),
                label: 'Acknowledge & Continue',
                isEnabled: state.canAcknowledge,
                enableTapGuard: false,
                onPressed: state.canAcknowledge ? onAcknowledgeAndContinue : null,
              ),
              const SizedBox(height: Spacing.xs),
              TextButton(
                key: const ValueKey<String>('boot-recovery-bypass-btn'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: PosColors.onWarningContainer,
                  disabledForegroundColor: PosColors.onSurfaceVariant,
                ),
                onPressed: state.canBypass
                    ? () async {
                        final result = await onRequestSupervisorBypass(context);
                        if (result != null && context.mounted) {
                          bloc.add(BootRecoverySupervisorBypassConfirmed(result));
                        }
                      }
                    : null,
                child: Text(
                  state.canBypass
                      ? 'Supervisor Exception Bypass'
                      : 'Supervisor Exception Bypass (${state.bypassRemainingSeconds}s)',
                  style: PosTypography.labelLg,
                ),
              ),
            ],
          ),
        );
      },
    );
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
        Text(label, style: PosTypography.labelMd.copyWith(color: PosColors.onSurface)),
        const SizedBox(width: Spacing.sm),
        Flexible(child: valueWidget),
      ],
    );
  }
}
