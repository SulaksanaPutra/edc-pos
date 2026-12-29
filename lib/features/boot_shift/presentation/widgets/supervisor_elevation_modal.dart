import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/filter_chip.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pin_dots.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/smooth_step_switcher.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/financial/idr_formatter.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_cubit.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_cubit.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_state.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_lockout_card.dart';

part 'supervisor_refund_bounds_field.dart';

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
  final ValueNotifier<_ElevationStep> _step = ValueNotifier<_ElevationStep>(_ElevationStep.details);

  @override
  void initState() {
    super.initState();
    final initialState = context.read<SupervisorElevationCubit>().state;
    _hasDetailsStep =
        initialState.allowedReasonCodes.isNotEmpty ||
        initialState.refundBounds != null ||
        initialState.requiresVelocityReauth;
    _step.value = _hasDetailsStep ? _ElevationStep.details : _ElevationStep.pin;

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
    _step.dispose();
    _refundController.dispose();
    super.dispose();
  }

  void _handleAuthorize(SupervisorElevationCubit cubit) {
    if (cubit.submit() != null) {
      widget.onAuthorized?.call();
    }
  }

  Widget _buildDetailsStep(SupervisorElevationCubit cubit, SupervisorElevationState state) {
    final canContinue =
        state.selectedReasonCode != null && state.isRefundValid && state.isVelocitySatisfied;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (state.allowedReasonCodes.isNotEmpty) ...<Widget>[
          const Text('Reason Code', style: PosTypography.labelLg),
          const SizedBox(height: Spacing.xs),
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.xs,
            children: state.allowedReasonCodes
                .map(
                  (code) => PosFilterChip(
                    key: ValueKey<String>('reason-chip-${code.wireValue}'),
                    label: _labelForReason(code),
                    selected: state.selectedReasonCode == code,
                    size: PosFilterChipSize.compact,
                    onSelected: (_) => cubit.selectReasonCode(code),
                  ),
                )
                .toList(growable: false),
          ),
        ],
        if (state.refundBounds case final bounds?) ...<Widget>[
          const SizedBox(height: Spacing.md),
          _RefundBoundsField(
            bounds: bounds,
            controller: _refundController,
            errorText: !state.isRefundValid ? state.errorMessage : null,
          ),
          const SizedBox(height: Spacing.sm),
          NumericKeypad(
            mode: KeypadMode.currencyGrid,
            spacing: Spacing.sm,
            onDigitPressed: (d) => _appendRefundDigits(cubit, d),
            onBackspace: () => _backspaceRefund(cubit),
          ),
        ],
        if (state.requiresVelocityReauth) ...<Widget>[
          const SizedBox(height: Spacing.md),
          const CalloutBanner(
            key: ValueKey<String>('velocity-reauth-banner'),
            tone: CalloutTone.warning,
            title: 'Velocity Suspicion Re-Authentication',
            message:
                'ERR_VELOCITY_SUSPICION detected. Confirm you verified the customer and terminal activity.',
            isLiveRegion: true,
          ),
          const SizedBox(height: Spacing.xs),
          CheckboxListTile(
            key: const ValueKey<String>('velocity-reauth-checkbox'),
            contentPadding: EdgeInsets.zero,
            value: state.velocityReauthConfirmed,
            onChanged: (v) => cubit.setVelocityReauthConfirmed(confirmed: v ?? false),
            title: const Text(
              'I confirm secondary velocity verification',
              style: PosTypography.bodyMd,
            ),
          ),
        ],
        const SizedBox(height: Spacing.md),
        PrimaryButton(
          key: const ValueKey<String>('supervisor-continue-pin-btn'),
          label: 'Continue to PIN',
          isEnabled: canContinue,
          onPressed: () => _step.value = _ElevationStep.pin,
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
          _PinStepSummary(selectedReason: selectedReason, refundMinor: refundMinor),
          const SizedBox(height: Spacing.md),
        ],
        const Center(child: Text('Enter Supervisor PIN', style: PosTypography.labelLg)),
        const SizedBox(height: Spacing.lg),
        Center(
          child: PinDots(
            enteredLength: state.enteredPin.length,
            hasError: state.errorMessage != null || lockoutState.inlineWarning != null,
            errorMessage: state.errorMessage ?? lockoutState.inlineWarning,
            shakeKey: state.shakeKey + lockoutState.shakeKey,
          ),
        ),
        const SizedBox(height: Spacing.md),
        Center(
          child: NumericKeypad(
            onDigitPressed: cubit.appendDigit,
            onBackspace: cubit.backspace,
            onClear: cubit.clearPin,
          ),
        ),
        const SizedBox(height: Spacing.md),
        SmoothStepSwitcher(
          animateSize: false,
          slide: false,
          child: _hasDetailsStep
              ? Row(
                  key: const ValueKey<String>('supervisor-pin-actions-with-back'),
                  children: <Widget>[
                    Expanded(
                      child: SecondaryButton(
                        key: const ValueKey<String>('supervisor-back-btn'),
                        label: 'Back',
                        onPressed: () => _step.value = _ElevationStep.details,
                      ),
                    ),
                    const SizedBox(width: Spacing.md),
                    Expanded(
                      flex: 2,
                      child: PrimaryButton(
                        key: const ValueKey<String>('supervisor-authorize-btn'),
                        label: 'Authorize Action',
                        isEnabled: state.canSubmit,
                        onPressed: () => _handleAuthorize(cubit),
                      ),
                    ),
                  ],
                )
              : PrimaryButton(
                  key: const ValueKey<String>('supervisor-authorize-btn'),
                  label: 'Authorize Action',
                  isEnabled: state.canSubmit,
                  onPressed: () => _handleAuthorize(cubit),
                ),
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

            return ModalSheet(
              title: widget.title,
              maxWidth: 520,
              child: ValueListenableBuilder<_ElevationStep>(
                valueListenable: _step,
                builder: (context, step, _) {
                  final stepChild = lockoutState.isKeypadLocked
                      ? TerminalLockoutCard(
                          key: const ValueKey<String>('elevation-step-lockout'),
                          state: lockoutState,
                          terminalId: widget.terminalId,
                          onScanSupervisorOverrideQr: widget.onScanSupervisorOverrideQr,
                        )
                      : step == _ElevationStep.details
                      ? KeyedSubtree(
                          key: const ValueKey<String>('elevation-step-details'),
                          child: _buildDetailsStep(cubit, state),
                        )
                      : KeyedSubtree(
                          key: const ValueKey<String>('elevation-step-pin'),
                          child: _buildPinStep(cubit, lockoutState, state),
                        );

                  return SmoothStepSwitcher(child: stepChild);
                },
              ),
            );
          },
        );
      },
    );
  }
}
