import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_numeric_keypad.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_pin_dots.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/domain/enums/structured_reason_code.dart';
import 'package:aegistill_mpos/domain/financial/idr_formatter.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_elevation_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_elevation_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/terminal_lockout_card.dart';
import 'package:flutter/material.dart';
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

enum _ElevationStep { details, pin }

class _SupervisorElevationModalState extends State<SupervisorElevationModal> {
  static const int _maxRefundDigits = 10;

  final TextEditingController _refundController = TextEditingController();
  String _rawRefundDigits = '';
  bool _hasDetailsStep = true;
  _ElevationStep _step = _ElevationStep.details;

  @override
  void initState() {
    super.initState();
    final initialState = context.read<SupervisorElevationCubit>().state;
    _hasDetailsStep =
        initialState.allowedReasonCodes.isNotEmpty ||
        initialState.refundBounds != null ||
        initialState.requiresVelocityReauth;
    _step = _hasDetailsStep ? _ElevationStep.details : _ElevationStep.pin;

    final initialAmount = initialState.refundAmountMinor;
    if (initialAmount != null && initialAmount >= 0) {
      _rawRefundDigits = initialAmount.toString();
      _syncRefundController();
    }
  }

  String _formatRefundDigits(String rawDigits) {
    if (rawDigits.isEmpty) {
      return '';
    }
    final parsed = int.tryParse(rawDigits);
    if (parsed == null || parsed < 0) {
      return rawDigits;
    }
    return IdrFormatter.format(parsed).replaceFirst('Rp ', '');
  }

  void _syncRefundController() {
    final formatted = _formatRefundDigits(_rawRefundDigits);
    _refundController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  void _appendRefundDigits(SupervisorElevationCubit cubit, String digits) {
    if (!RegExp(r'^\d+$').hasMatch(digits)) {
      return;
    }
    final base = _rawRefundDigits == '0' ? '' : _rawRefundDigits;
    final normalized = '$base$digits'.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (normalized.length > _maxRefundDigits) {
      return;
    }
    _rawRefundDigits = normalized;
    _syncRefundController();
    cubit.setRefundAmountMinor(int.tryParse(_rawRefundDigits) ?? 0);
  }

  void _backspaceRefund(SupervisorElevationCubit cubit) {
    if (_rawRefundDigits.isEmpty) {
      return;
    }
    _rawRefundDigits = _rawRefundDigits.substring(0, _rawRefundDigits.length - 1);
    _syncRefundController();
    cubit.setRefundAmountMinor(int.tryParse(_rawRefundDigits) ?? 0);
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

  Widget _buildDetailsStep(SupervisorElevationCubit cubit, SupervisorElevationState state) {
    final canContinue =
        state.selectedReasonCode != null && state.isRefundValid && state.isVelocitySatisfied;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          widget.actionSummary,
          style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
        ),
        if (state.allowedReasonCodes.isNotEmpty) ...<Widget>[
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
        ],
        if (state.refundBounds case final bounds?) ...<Widget>[
          const SizedBox(height: AegisSpacing.md),
          _RefundBoundsField(
            bounds: bounds,
            controller: _refundController,
            errorText: !state.isRefundValid ? state.errorMessage : null,
          ),
          const SizedBox(height: AegisSpacing.sm),
          AegisNumericKeypad(
            mode: AegisKeypadMode.currencyGrid,
            spacing: AegisSpacing.sm,
            onDigitPressed: (d) => _appendRefundDigits(cubit, d),
            onBackspace: () => _backspaceRefund(cubit),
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
            onChanged: (v) => cubit.setVelocityReauthConfirmed(confirmed: v ?? false),
            title: const Text(
              'I confirm secondary velocity verification',
              style: AegisTypography.bodyMd,
            ),
          ),
        ],
        const SizedBox(height: AegisSpacing.md),
        AegisPrimaryButton(
          key: const ValueKey<String>('supervisor-continue-pin-btn'),
          label: 'Continue to PIN',
          isEnabled: canContinue,
          onPressed: () {
            setState(() => _step = _ElevationStep.pin);
          },
        ),
      ],
    );
  }

  Widget _buildPinStep(
    SupervisorElevationCubit cubit,
    PinLockoutState lockoutState,
    SupervisorElevationState state,
  ) {
    final selectedReason = state.selectedReasonCode;
    final refundMinor = state.refundBounds != null ? state.refundAmountMinor : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (selectedReason != null || refundMinor != null) ...<Widget>[
          AegisInsetContainer(
            key: const ValueKey<String>('supervisor-pin-summary'),
            hasBorder: true,
            padding: const EdgeInsets.symmetric(
              horizontal: AegisSpacing.md,
              vertical: AegisSpacing.sm,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AegisSpacing.md,
              runSpacing: AegisSpacing.xs,
              children: <Widget>[
                if (selectedReason != null)
                  Text(
                    _labelForReason(selectedReason),
                    style: AegisTypography.labelLg.copyWith(color: AegisColors.onSurface),
                  ),
                if (refundMinor != null)
                  AegisCurrencyText(
                    amountMinor: refundMinor,
                    style: AegisTypography.labelLg.copyWith(color: AegisColors.onSurface),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AegisSpacing.md),
        ],
        const Center(
          child: Text('Enter Supervisor PIN', style: AegisTypography.labelLg),
        ),
        const SizedBox(height: AegisSpacing.sm),
        Center(
          child: AegisPinDots(
            enteredLength: state.enteredPin.length,
            hasError: state.errorMessage != null || lockoutState.inlineWarning != null,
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
        if (_hasDetailsStep)
          Row(
            children: <Widget>[
              Expanded(
                child: AegisSecondaryButton(
                  key: const ValueKey<String>('supervisor-back-btn'),
                  label: 'Back',
                  onPressed: () {
                    setState(() => _step = _ElevationStep.details);
                  },
                ),
              ),
              const SizedBox(width: AegisSpacing.md),
              Expanded(
                flex: 2,
                child: AegisPrimaryButton(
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
              ),
            ],
          )
        else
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
    );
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
                  : _step == _ElevationStep.details
                  ? _buildDetailsStep(cubit, state)
                  : _buildPinStep(cubit, lockoutState, state),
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
    this.errorText,
  });

  final SupervisorRefundBounds bounds;
  final TextEditingController controller;
  final String? errorText;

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
          readOnly: true,
          keyboardType: TextInputType.none,
          enableInteractiveSelection: false,
          showCursor: false,
          scrollPadding: const EdgeInsets.only(bottom: 96),
          decoration: InputDecoration(
            prefixText: 'Rp ',
            errorText: errorText,
            border: const OutlineInputBorder(borderRadius: AegisRadii.controlRadius),
            isDense: true,
          ),
        ),
      ],
    );
  }
}
