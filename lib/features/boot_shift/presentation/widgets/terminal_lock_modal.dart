import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/filter_chip.dart';
import 'package:pos/core/ui/primitives/numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pin_dots.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/features/boot_shift/application/terminal_lock_mode.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_cubit.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';
import 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_cubit.dart';
import 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_state.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_lockout_card.dart';

class TerminalLockModal extends StatelessWidget {
  const TerminalLockModal({
    required this.activeOwnerName,
    required this.onScanSupervisorOverrideQr,
    super.key,
    this.terminalId,
    this.onUnlocked,
  });

  final String activeOwnerName;
  final VoidCallback onScanSupervisorOverrideQr;
  final String? terminalId;
  final VoidCallback? onUnlocked;

  static Future<void> show({
    required BuildContext context,
    required TerminalLockCubit lockCubit,
    required PinLockoutCubit lockoutCubit,
    required String activeOwnerName,
    required VoidCallback onScanSupervisorOverrideQr,
    String? terminalId,
    VoidCallback? onUnlocked,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BlocProvider<TerminalLockCubit>.value(
        value: lockCubit,
        child: BlocProvider<PinLockoutCubit>.value(
          value: lockoutCubit,
          child: TerminalLockModal(
            activeOwnerName: activeOwnerName,
            terminalId: terminalId,
            onScanSupervisorOverrideQr: onScanSupervisorOverrideQr,
            onUnlocked: onUnlocked,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: BlocConsumer<TerminalLockCubit, TerminalLockState>(
        listenWhen: (previous, current) => !previous.isUnlocked && current.isUnlocked,
        listener: (context, state) {
          onUnlocked?.call();
        },
        builder: (context, state) {
          final cubit = context.read<TerminalLockCubit>();
          return BlocBuilder<PinLockoutCubit, PinLockoutState>(
            builder: (context, lockoutState) {
              return ModalSheet(
                title: 'Terminal Locked',
                isBlocking: true,
                showCloseButton: false,
                maxWidth: 480,
                child: lockoutState.isKeypadLocked
                    ? TerminalLockoutCard(
                        state: lockoutState,
                        terminalId: terminalId,
                        onScanSupervisorOverrideQr: onScanSupervisorOverrideQr,
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Wrap(
                            spacing: Spacing.sm,
                            runSpacing: Spacing.xs,
                            children: <Widget>[
                              PosFilterChip(
                                key: const ValueKey<String>('lock-mode-owner'),
                                label: 'Owner Unlock',
                                selected: state.mode == TerminalLockMode.ownerUnlock,
                                size: PosFilterChipSize.compact,
                                onSelected: (_) => cubit.setMode(TerminalLockMode.ownerUnlock),
                              ),
                              PosFilterChip(
                                key: const ValueKey<String>('lock-mode-supervisor'),
                                label: 'Supervisor Takeover',
                                selected: state.mode == TerminalLockMode.supervisorTakeover,
                                size: PosFilterChipSize.compact,
                                onSelected: (_) =>
                                    cubit.setMode(TerminalLockMode.supervisorTakeover),
                              ),
                            ],
                          ),
                          if (state.mode == TerminalLockMode.supervisorTakeover) ...<Widget>[
                            const SizedBox(height: Spacing.sm),
                            const CalloutBanner(
                              key: ValueKey<String>('takeover-audit-banner'),
                              tone: CalloutTone.warning,
                              title: 'Supervisor Takeover',
                              message:
                                  'Reassigns active shift operator and writes an '
                                  'immutable audit record to local WAL.',
                            ),
                          ],
                          const SizedBox(height: Spacing.md),
                          Center(
                            child: PinDots(
                              enteredLength: state.enteredPin.length,
                              hasError: state.errorMessage != null,
                              errorMessage: state.errorMessage,
                              shakeKey: state.shakeKey,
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
                          PrimaryButton(
                            key: const ValueKey<String>('terminal-unlock-submit'),
                            label: state.mode == TerminalLockMode.ownerUnlock
                                ? 'Unlock Terminal'
                                : 'Authorize Takeover',
                            isLoading: state.isBusy,
                            onPressed: state.isPinComplete && !state.isBusy
                                ? cubit.submitPin
                                : null,
                          ),
                        ],
                      ),
              );
            },
          );
        },
      ),
    );
  }
}
