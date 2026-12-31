import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/notice_text.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_pin_dots.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_bloc.dart';

class OpenShiftPinModal extends StatelessWidget {
  const OpenShiftPinModal({super.key});

  static Future<void> show(BuildContext context, OpenShiftBloc bloc) {
    return PosModalSheet.present<void>(
      context: context,
      builder: (_) =>
          BlocProvider<OpenShiftBloc>.value(value: bloc, child: const OpenShiftPinModal()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<OpenShiftBloc>();
    return BlocConsumer<OpenShiftBloc, OpenShiftState>(
      listenWhen: (previous, current) =>
          previous.committedShift == null && current.committedShift != null,
      listener: (listenerContext, _) {
        unawaited(Navigator.of(listenerContext).maybePop());
      },
      builder: (modalContext, state) {
        final operator = state.selectedOperator;
        return PosModalSheet(
          title: context.strings.bootShift.enterPasscode,
          onClose: () => unawaited(Navigator.of(modalContext).maybePop()),
          footer: PosPrimaryButton(
            key: const ValueKey<String>('open-shift-cta'),
            label: context.strings.bootShift.openShift,
            isEnabled: state.canOpenShift,
            isLoading: state.isSubmitting,
            onPressed: () => bloc.add(const OpenShiftSubmitted()),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      operator == null
                          ? context.strings.bootShift.enterPasscodeHint
                          : operator.displayName,
                      style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  PosSecondaryButton(
                    key: const ValueKey<String>('keypad-shuffle-toggle'),
                    label: state.randomizeDigits
                        ? context.strings.bootShift.shuffled
                        : context.strings.bootShift.shuffle,
                    leadingIcon: LucideIcons.shuffle,
                    onPressed: () => bloc.add(const OpenShiftRandomizeDigitsToggled()),
                  ),
                ],
              ),
              const SizedBox(height: Spacing.xl),
              Center(
                child: PosPinDots(
                  enteredLength: state.enteredPin.length,
                  hasError: state.pinError != null,
                  errorMessage: context.strings.notices.maybeText(state.pinError),
                  shakeKey: state.shakeKey,
                ),
              ),
              const SizedBox(height: Spacing.xl),
              Center(
                child: PosNumericKeypad(
                  randomizeDigits: state.randomizeDigits,
                  shuffleSeed: state.shuffleSeed,
                  onDigitPressed: (digit) => bloc.add(OpenShiftPinDigitPressed(digit)),
                  onBackspace: () => bloc.add(const OpenShiftPinBackspacePressed()),
                  onClear: () => bloc.add(const OpenShiftPinCleared()),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
