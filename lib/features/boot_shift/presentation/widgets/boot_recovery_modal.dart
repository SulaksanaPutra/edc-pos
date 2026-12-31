import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_text_button.dart';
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
    return PosModalSheet.present<void>(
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

        return PosModalSheet(
          isBlocking: true,
          showCloseButton: false,
          title: context.strings.bootShift.unresolvedPayment,
          leading: const PosIconBadge(
            icon: LucideIcons.triangleAlert,
            tone: IconBadgeTone.warningSoft,
            animate: true,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                context.strings.bootShift.unresolvedPaymentMessage,
                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
              ),
              const SizedBox(height: Spacing.md),
              PosInsetContainer(
                hasBorder: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _MetadataRow(
                      label: context.strings.bootShift.transactionAmount,
                      valueWidget: leg != null
                          ? PosCurrencyText(
                              key: const ValueKey<String>('boot-recovery-amount'),
                              amountMinor: leg.amountMinor.minor,
                              style: PosTypography.labelLg,
                            )
                          : Text(context.strings.bootShift.cleared, style: PosTypography.labelLg),
                    ),
                    const Divider(height: Spacing.md, color: PosColors.outlineVariant),
                    _MetadataRow(
                      label: context.strings.bootShift.timestamp,
                      valueWidget: Text(
                        leg != null
                            ? DateTimeFormatter.formatServerTimestamp(
                                leg.createdAtServerMs,
                                language: context.strings.language,
                              )
                            : context.strings.bootShift.notAvailable,
                        style: PosTypography.monoSm,
                      ),
                    ),
                    const Divider(height: Spacing.md, color: PosColors.outlineVariant),
                    _MetadataRow(
                      label: context.strings.bootShift.internalReference,
                      valueWidget: Text(
                        leg != null
                            ? (leg.edcReference ?? leg.idempotencyKey)
                            : context.strings.bootShift.notAvailable,
                        style: PosTypography.monoSm,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Divider(height: Spacing.md, color: PosColors.outlineVariant),
                    _MetadataRow(
                      label: context.strings.bootShift.terminalId,
                      valueWidget: Text(state.terminalId, style: PosTypography.monoSm),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Spacing.md),
              PosCalloutBanner(
                title: state.errorMessage != null
                    ? context.strings.bootShift.inquiryDelayed
                    : context.strings.bootShift.recoveryStatus,
                tone: state.errorMessage != null ? CalloutTone.warning : CalloutTone.info,
                message: context.strings.notices.text(state.errorMessage ?? state.statusMessage),
              ),
              const SizedBox(height: Spacing.md),
              if (!state.canAcknowledge) ...<Widget>[
                PosSecondaryButton(
                  key: const ValueKey<String>('boot-recovery-retry-btn'),
                  label: isInquiring
                      ? context.strings.bootShift.checkingPayment
                      : context.strings.bootShift.checkPaymentStatus,
                  isExpanded: true,
                  isLoading: isInquiring,
                  isEnabled: !isInquiring && leg != null,
                  onPressed: isInquiring
                      ? null
                      : () => bloc.add(const BootRecoveryLegReconciliationRequested()),
                ),
                const SizedBox(height: Spacing.sm),
              ],
              PosPrimaryButton(
                key: const ValueKey<String>('boot-recovery-acknowledge-btn'),
                label: context.strings.bootShift.acknowledgeContinue,
                isEnabled: state.canAcknowledge,
                enableTapGuard: false,
                onPressed: state.canAcknowledge ? onAcknowledgeAndContinue : null,
              ),
              const SizedBox(height: Spacing.xs),
              PosTextButton(
                key: const ValueKey<String>('boot-recovery-bypass-btn'),
                foregroundColor: PosColors.onWarningContainer,
                onPressed: state.canBypass
                    ? () async {
                        final result = await onRequestSupervisorBypass(context);
                        if (result != null && context.mounted) {
                          bloc.add(BootRecoverySupervisorBypassConfirmed(result));
                        }
                      }
                    : null,
                label: state.canBypass
                    ? context.strings.bootShift.exceptionBypass
                    : context.strings.bootShift.exceptionBypassIn(state.bypassRemainingSeconds),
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
