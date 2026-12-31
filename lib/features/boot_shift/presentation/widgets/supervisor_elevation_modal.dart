import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/copy/notice_text.dart';
import 'package:pos/core/copy/strings/boot_shift_strings.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_pin_dots.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/financial/idr_formatter.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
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
    final initialState = context.read<SupervisorElevationBloc>().state;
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

  void _appendRefundDigits(SupervisorElevationBloc bloc, String digits) {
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
    bloc.add(SupervisorElevationRefundAmountChanged(int.tryParse(_rawRefundDigits) ?? 0));
  }

  void _backspaceRefund(SupervisorElevationBloc bloc) {
    if (_rawRefundDigits.isEmpty) {
      return;
    }
    _rawRefundDigits = _rawRefundDigits.substring(0, _rawRefundDigits.length - 1);
    _syncRefundController();
    bloc.add(SupervisorElevationRefundAmountChanged(int.tryParse(_rawRefundDigits) ?? 0));
  }

  @override
  void dispose() {
    _step.dispose();
    _refundController.dispose();
    super.dispose();
  }

  void _handleAuthorize(SupervisorElevationBloc bloc) {
    bloc.add(const SupervisorElevationSubmitted());
  }

  Widget _buildDetailsStep(SupervisorElevationBloc bloc, SupervisorElevationState state) {
    final canContinue =
        state.selectedReasonCode != null && state.isRefundValid && state.isVelocitySatisfied;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (state.allowedReasonCodes.isNotEmpty) ...<Widget>[
          Text(context.strings.bootShift.reasonCode, style: PosTypography.labelLg),
          const SizedBox(height: Spacing.xs),
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.xs,
            children: state.allowedReasonCodes
                .map(
                  (code) => PosFilterChip(
                    key: ValueKey<String>('reason-chip-${code.wireValue}'),
                    label: _labelForReason(context.strings.bootShift, code),
                    selected: state.selectedReasonCode == code,
                    size: PosFilterChipSize.compact,
                    onSelected: (_) => bloc.add(SupervisorElevationReasonCodeSelected(code)),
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
            errorText: !state.isRefundValid
                ? context.strings.notices.maybeText(state.errorMessage)
                : null,
          ),
          const SizedBox(height: Spacing.sm),
          PosNumericKeypad(
            mode: KeypadMode.currencyGrid,
            spacing: Spacing.sm,
            onDigitPressed: (d) => _appendRefundDigits(bloc, d),
            onBackspace: () => _backspaceRefund(bloc),
          ),
        ],
        if (state.requiresVelocityReauth) ...<Widget>[
          const SizedBox(height: Spacing.md),
          PosCalloutBanner(
            key: const ValueKey<String>('velocity-reauth-banner'),
            tone: CalloutTone.warning,
            title: context.strings.bootShift.cardActivityTitle,
            message: context.strings.bootShift.cardActivityMessage,
            isLiveRegion: true,
          ),
          const SizedBox(height: Spacing.xs),
          CheckboxListTile(
            key: const ValueKey<String>('velocity-reauth-checkbox'),
            contentPadding: EdgeInsets.zero,
            value: state.velocityReauthConfirmed,
            onChanged: (v) =>
                bloc.add(SupervisorElevationVelocityReauthChanged(confirmed: v ?? false)),
            title: Text(context.strings.bootShift.cardActivityConfirm, style: PosTypography.bodyMd),
          ),
        ],
        const SizedBox(height: Spacing.md),
        PosPrimaryButton(
          key: const ValueKey<String>('supervisor-continue-pin-btn'),
          label: context.strings.bootShift.continueToPin,
          isEnabled: canContinue,
          onPressed: () => _step.value = _ElevationStep.pin,
        ),
      ],
    );
  }

  Widget _buildPinStep(
    SupervisorElevationBloc bloc,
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
        Center(
          child: Text(context.strings.bootShift.enterSupervisorPin, style: PosTypography.labelLg),
        ),
        const SizedBox(height: Spacing.lg),
        Center(
          child: PosPinDots(
            enteredLength: state.enteredPin.length,
            hasError: state.errorMessage != null || lockoutState.inlineWarning != null,
            errorMessage: context.strings.notices.maybeText(
              state.errorMessage ?? lockoutState.inlineWarning,
            ),
            shakeKey: state.shakeKey + lockoutState.shakeKey,
          ),
        ),
        const SizedBox(height: Spacing.md),
        Center(
          child: PosNumericKeypad(
            onDigitPressed: (digit) => bloc.add(SupervisorElevationPinDigitPressed(digit)),
            onBackspace: () => bloc.add(const SupervisorElevationPinBackspacePressed()),
            onClear: () => bloc.add(const SupervisorElevationPinCleared()),
          ),
        ),
        const SizedBox(height: Spacing.md),
        PosSmoothStepSwitcher(
          animateSize: false,
          slide: false,
          child: _hasDetailsStep
              ? Row(
                  key: const ValueKey<String>('supervisor-pin-actions-with-back'),
                  children: <Widget>[
                    Expanded(
                      child: PosSecondaryButton(
                        key: const ValueKey<String>('supervisor-back-btn'),
                        label: context.strings.common.back,
                        onPressed: () => _step.value = _ElevationStep.details,
                      ),
                    ),
                    const SizedBox(width: Spacing.md),
                    Expanded(
                      flex: 2,
                      child: PosPrimaryButton(
                        key: const ValueKey<String>('supervisor-authorize-btn'),
                        label: context.strings.bootShift.authorizeAction,
                        isEnabled: state.canSubmit,
                        onPressed: () => _handleAuthorize(bloc),
                      ),
                    ),
                  ],
                )
              : PosPrimaryButton(
                  key: const ValueKey<String>('supervisor-authorize-btn'),
                  label: context.strings.bootShift.authorizeAction,
                  isEnabled: state.canSubmit,
                  onPressed: () => _handleAuthorize(bloc),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PinLockoutBloc, PinLockoutState>(
      builder: (context, lockoutState) {
        return BlocConsumer<SupervisorElevationBloc, SupervisorElevationState>(
          listenWhen: (previous, current) =>
              previous.authorizedResult == null && current.authorizedResult != null,
          listener: (context, state) {
            widget.onAuthorized?.call();
          },
          builder: (context, state) {
            final bloc = context.read<SupervisorElevationBloc>();

            return PosModalSheet(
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
                          child: _buildDetailsStep(bloc, state),
                        )
                      : KeyedSubtree(
                          key: const ValueKey<String>('elevation-step-pin'),
                          child: _buildPinStep(bloc, lockoutState, state),
                        );

                  return PosSmoothStepSwitcher(child: stepChild);
                },
              ),
            );
          },
        );
      },
    );
  }
}
