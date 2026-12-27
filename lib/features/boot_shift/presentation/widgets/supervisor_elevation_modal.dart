import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_numeric_keypad.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_pin_dots.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/domain/enums/structured_reason_code.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_elevation_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_elevation_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/terminal_lockout_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Canonical reusable Supervisor Elevation modal (`docs/ui-contract.md` Section 3.2)
/// reused across 01C, 05A, 05C, and 05D.
class SupervisorElevationModal extends StatefulWidget {
  const SupervisorElevationModal({
    required this.title,
    required this.actionSummary,
    required this.onScanSupervisorOverrideQr,
    super.key,
    this.terminalId,
    this.onAuthorized,
  });

  final String title;
  final String actionSummary;
  final VoidCallback onScanSupervisorOverrideQr;
  final String? terminalId;
  final VoidCallback? onAuthorized;

  @override
  State<SupervisorElevationModal> createState() => _SupervisorElevationModalState();
}

class _SupervisorElevationModalState extends State<SupervisorElevationModal> {
  final TextEditingController _refundController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final initialAmount = context.read<SupervisorElevationCubit>().state.refundAmountMinor;
    if (initialAmount != null) {
      _refundController.text = '$initialAmount';
    }
  }

  @override
  void dispose() {
    _refundController.dispose();
    super.dispose();
  }

  static String _labelForReason(StructuredReasonCode code) {
    return switch (code) {
      StructuredReasonCode.defectiveProduct => 'Defective Product',
      StructuredReasonCode.customerCancellation => 'Customer Cancellation',
      StructuredReasonCode.duplicateCharge => 'Duplicate Charge',
      StructuredReasonCode.fraudDispute => 'Fraud Dispute',
      StructuredReasonCode.eodVarianceApproved => 'EOD Variance Approved',
      StructuredReasonCode.bootRecoveryDeferred => 'Boot Recovery Deferred',
    };
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PinLockoutCubit, PinLockoutState>(
      builder: (context, lockoutState) {
        return BlocBuilder<SupervisorElevationCubit, SupervisorElevationState>(
          builder: (context, state) {
            final cubit = context.read<SupervisorElevationCubit>();

            return AegisModalSheet(
              title: widget.title,
              maxWidth: 520,
              child: lockoutState.isKeypadLocked
                  ? TerminalLockoutCard(
                      state: lockoutState,
                      terminalId: widget.terminalId,
                      onScanSupervisorOverrideQr: widget.onScanSupervisorOverrideQr,
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          widget.actionSummary,
                          style: AegisTypography.bodyMd.copyWith(
                            color: AegisColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AegisSpacing.md),
                        const Text('Reason Code', style: AegisTypography.labelLg),
                        const SizedBox(height: AegisSpacing.xs),
                        Wrap(
                          spacing: AegisSpacing.sm,
                          runSpacing: AegisSpacing.xs,
                          children: state.allowedReasonCodes
                              .map(
                                (code) => AegisFilterChip(
                                  key: ValueKey<String>('reason-chip-${code.wireValue}'),
                                  label: _labelForReason(code),
                                  selected: state.selectedReasonCode == code,
                                  size: AegisFilterChipSize.compact,
                                  onSelected: (_) => cubit.selectReasonCode(code),
                                ),
                              )
                              .toList(growable: false),
                        ),
                        if (state.refundBounds case final bounds?) ...<Widget>[
                          const SizedBox(height: AegisSpacing.md),
                          _RefundBoundsField(
                            bounds: bounds,
                            controller: _refundController,
                            onChanged: (raw) {
                              final parsed = int.tryParse(raw.trim()) ?? 0;
                              cubit.setRefundAmountMinor(parsed);
                            },
                          ),
                        ],
                        if (state.requiresVelocityReauth) ...<Widget>[
                          const SizedBox(height: AegisSpacing.md),
                          const AegisCalloutBanner(
                            key: ValueKey<String>('velocity-reauth-banner'),
                            tone: AegisCalloutTone.warning,
                            title: 'Velocity Suspicion Re-Authentication',
                            message:
                                'ERR_VELOCITY_SUSPICION detected. Confirm you verified the customer and terminal activity.',
                            isLiveRegion: true,
                          ),
                          const SizedBox(height: AegisSpacing.xs),
                          CheckboxListTile(
                            key: const ValueKey<String>('velocity-reauth-checkbox'),
                            contentPadding: EdgeInsets.zero,
                            value: state.velocityReauthConfirmed,
                            onChanged: (v) =>
                                cubit.setVelocityReauthConfirmed(confirmed: v ?? false),
                            title: const Text(
                              'I confirm secondary velocity verification',
                              style: AegisTypography.bodyMd,
                            ),
                          ),
                        ],
                        const SizedBox(height: AegisSpacing.md),
                        Center(
                          child: AegisPinDots(
                            enteredLength: state.enteredPin.length,
                            hasError:
                                state.errorMessage != null || lockoutState.inlineWarning != null,
                            errorMessage: state.errorMessage ?? lockoutState.inlineWarning,
                            shakeKey: state.shakeKey + lockoutState.shakeKey,
                          ),
                        ),
                        const SizedBox(height: AegisSpacing.md),
                        Center(
                          child: AegisNumericKeypad(
                            onDigitPressed: cubit.appendDigit,
                            onBackspace: cubit.backspace,
                            onClear: cubit.clearPin,
                          ),
                        ),
                        const SizedBox(height: AegisSpacing.md),
                        AegisPrimaryButton(
                          key: const ValueKey<String>('supervisor-authorize-btn'),
                          label: 'Authorize Action',
                          isEnabled: state.canSubmit,
                          onPressed: () {
                            final result = cubit.submit();
                            if (result != null) {
                              widget.onAuthorized?.call();
                            }
                          },
                        ),
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}

class _RefundBoundsField extends StatelessWidget {
  const _RefundBoundsField({
    required this.bounds,
    required this.controller,
    required this.onChanged,
  });

  final SupervisorRefundBounds bounds;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AegisSpacing.xs,
          runSpacing: AegisSpacing.xs,
          children: <Widget>[
            const Text('Refund Amount (IDR)', style: AegisTypography.labelLg),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Max ',
                  style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
                ),
                AegisCurrencyText(
                  amountMinor: bounds.maxRefundableMinor,
                  style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AegisSpacing.xs),
        TextField(
          key: const ValueKey<String>('supervisor-refund-input'),
          controller: controller,
          keyboardType: TextInputType.number,
          scrollPadding: const EdgeInsets.only(bottom: 96),
          inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            prefixText: 'Rp ',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
