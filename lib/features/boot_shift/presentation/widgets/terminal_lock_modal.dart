import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_numeric_keypad.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_pin_dots.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/features/boot_shift/application/terminal_lock_mode.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/terminal_lock_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/terminal_lock_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/terminal_lockout_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Canonical reusable Terminal Lock modal (`docs/ui-contract.md` Section 3.2)
/// enforcing `PopScope(canPop: false)` and `barrierDismissible: false` (UI-03).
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

  /// Presents `TerminalLockModal` as a non-dismissible blocking overlay (`UI-03`).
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
              return AegisModalSheet(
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
                          Text(
                            'Shift #${state.shift.batchNumber} is paused for $activeOwnerName. '
                            'Open batch and ${state.heldOrdersCount} held order(s) are preserved.',
                            style: AegisTypography.bodyMd.copyWith(
                              color: AegisColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AegisSpacing.md),
                          Wrap(
                            spacing: AegisSpacing.sm,
                            runSpacing: AegisSpacing.xs,
                            children: <Widget>[
                              AegisFilterChip(
                                key: const ValueKey<String>('lock-mode-owner'),
                                label: 'Owner Unlock',
                                selected: state.mode == TerminalLockMode.ownerUnlock,
                                size: AegisFilterChipSize.compact,
                                onSelected: (_) => cubit.setMode(TerminalLockMode.ownerUnlock),
                              ),
                              AegisFilterChip(
                                key: const ValueKey<String>('lock-mode-supervisor'),
                                label: 'Supervisor Takeover',
                                selected: state.mode == TerminalLockMode.supervisorTakeover,
                                size: AegisFilterChipSize.compact,
                                onSelected: (_) =>
                                    cubit.setMode(TerminalLockMode.supervisorTakeover),
                              ),
                            ],
                          ),
                          if (state.mode == TerminalLockMode.supervisorTakeover) ...<Widget>[
                            const SizedBox(height: AegisSpacing.sm),
                            const AegisCalloutBanner(
                              key: ValueKey<String>('takeover-audit-banner'),
                              tone: AegisCalloutTone.warning,
                              title: 'Supervisor Takeover',
                              message:
                                  'Reassigns active shift operator and writes an '
                                  'immutable audit record to local WAL.',
                            ),
                          ],
                          const SizedBox(height: AegisSpacing.md),
                          Center(
                            child: AegisPinDots(
                              enteredLength: state.enteredPin.length,
                              hasError: state.errorMessage != null,
                              errorMessage: state.errorMessage,
                              shakeKey: state.shakeKey,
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
