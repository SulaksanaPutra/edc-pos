import 'package:flutter/material.dart';
import 'package:pos/core/copy/notice_text.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_pin_dots.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_pin_step_summary.dart';

class SupervisorPinStep extends StatelessWidget {
  const SupervisorPinStep({
    required this.bloc,
    required this.lockoutState,
    required this.state,
    required this.hasDetailsStep,
    required this.onBack,
    required this.onAuthorize,
    super.key,
  });

  final SupervisorElevationBloc bloc;
  final PinLockoutState lockoutState;
  final SupervisorElevationState state;
  final bool hasDetailsStep;
  final VoidCallback onBack;
  final VoidCallback onAuthorize;

  @override
  Widget build(BuildContext context) {
    final selectedReason = state.selectedReasonCode;
    final refundMinor = state.refundBounds != null ? state.refundAmountMinor : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (selectedReason != null || refundMinor != null) ...<Widget>[
          SupervisorPinStepSummary(selectedReason: selectedReason, refundMinor: refundMinor),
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
          child: hasDetailsStep
              ? Row(
                  key: const ValueKey<String>('supervisor-pin-actions-with-back'),
                  children: <Widget>[
                    Expanded(
                      child: PosSecondaryButton(
                        key: const ValueKey<String>('supervisor-back-btn'),
                        label: context.strings.common.back,
                        onPressed: onBack,
                      ),
                    ),
                    const SizedBox(width: Spacing.md),
                    Expanded(
                      flex: 2,
                      child: PosPrimaryButton(
                        key: const ValueKey<String>('supervisor-authorize-btn'),
                        label: context.strings.bootShift.authorizeAction,
                        isEnabled: state.canSubmit,
                        onPressed: onAuthorize,
                      ),
                    ),
                  ],
                )
              : PosPrimaryButton(
                  key: const ValueKey<String>('supervisor-authorize-btn'),
                  label: context.strings.bootShift.authorizeAction,
                  isEnabled: state.canSubmit,
                  onPressed: onAuthorize,
                ),
        ),
      ],
    );
  }
}
