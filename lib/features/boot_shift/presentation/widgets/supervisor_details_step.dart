import 'package:flutter/material.dart';
import 'package:pos/core/copy/notice_text.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_reason_label.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_refund_bounds_field.dart';

class SupervisorDetailsStep extends StatelessWidget {
  const SupervisorDetailsStep({
    required this.bloc,
    required this.state,
    required this.refundController,
    required this.onRefundDigits,
    required this.onRefundBackspace,
    required this.onContinue,
    super.key,
  });

  final SupervisorElevationBloc bloc;
  final SupervisorElevationState state;
  final TextEditingController refundController;
  final ValueChanged<String> onRefundDigits;
  final VoidCallback onRefundBackspace;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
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
                    label: supervisorReasonLabel(context.strings.bootShift, code),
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
          SupervisorRefundBoundsField(
            bounds: bounds,
            controller: refundController,
            errorText: !state.isRefundValid
                ? context.strings.notices.maybeText(state.errorMessage)
                : null,
          ),
          const SizedBox(height: Spacing.sm),
          PosNumericKeypad(
            mode: KeypadMode.currencyGrid,
            spacing: Spacing.sm,
            onDigitPressed: onRefundDigits,
            onBackspace: onRefundBackspace,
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
          onPressed: onContinue,
        ),
      ],
    );
  }
}
