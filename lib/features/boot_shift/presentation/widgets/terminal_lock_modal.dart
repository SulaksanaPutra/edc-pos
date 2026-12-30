import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/core/ui/primitives/numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pin_dots.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/smooth_step_switcher.dart';
import 'package:pos/features/boot_shift/application/terminal_lock_mode.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_bloc.dart';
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
    required TerminalLockBloc lockBloc,
    required PinLockoutBloc lockoutBloc,
    required String activeOwnerName,
    required VoidCallback onScanSupervisorOverrideQr,
    String? terminalId,
    VoidCallback? onUnlocked,
  }) {
    return ModalSheet.present<void>(
      context: context,
      isBlocking: true,
      builder: (_) => BlocProvider<TerminalLockBloc>.value(
        value: lockBloc,
        child: BlocProvider<PinLockoutBloc>.value(
          value: lockoutBloc,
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
      child: BlocConsumer<TerminalLockBloc, TerminalLockState>(
        listenWhen: (previous, current) => !previous.isUnlocked && current.isUnlocked,
        listener: (context, state) {
          onUnlocked?.call();
        },
        builder: (context, state) {
          final bloc = context.read<TerminalLockBloc>();
          return BlocBuilder<PinLockoutBloc, PinLockoutState>(
            builder: (context, lockoutState) {
              final stepChild = lockoutState.isKeypadLocked
                  ? TerminalLockoutCard(
                      key: const ValueKey<String>('terminal-lock-step-lockout'),
                      state: lockoutState,
                      terminalId: terminalId,
                      onScanSupervisorOverrideQr: onScanSupervisorOverrideQr,
                    )
                  : !state.isKeypadVisible
                  ? Column(
                      key: const ValueKey<String>('terminal-lock-step-chooser'),
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const SizedBox(height: Spacing.md),
                        const Center(
                          child: IconBadge(
                            key: ValueKey<String>('terminal-lock-icon'),
                            icon: LucideIcons.lock,
                            tone: IconBadgeTone.neutralSubtle,
                            size: IconBadgeSize.hero,
                            shape: IconBadgeShape.circle,
                            animate: true,
                            loop: true,
                            pulseRing: true,
                          ),
                        ),
                        const SizedBox(height: Spacing.lg),
                        Text(
                          activeOwnerName,
                          textAlign: TextAlign.center,
                          style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                        ),
                        const SizedBox(height: Spacing.xs),
                        Text(
                          'Choose how to unlock this register.',
                          textAlign: TextAlign.center,
                          style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                        ),
                        const SizedBox(height: Spacing.xl),
                        PrimaryButton(
                          key: const ValueKey<String>('lock-mode-owner'),
                          label: 'Owner Unlock',
                          onPressed: () => bloc.add(
                            const TerminalLockModeSelected(TerminalLockMode.ownerUnlock),
                          ),
                        ),
                        const SizedBox(height: Spacing.sm),
                        SecondaryButton(
                          key: const ValueKey<String>('lock-mode-supervisor'),
                          label: 'Supervisor Takeover',
                          leadingIcon: LucideIcons.shieldCheck,
                          isExpanded: true,
                          onPressed: () => bloc.add(
                            const TerminalLockModeSelected(TerminalLockMode.supervisorTakeover),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      key: ValueKey<String>('terminal-lock-step-keypad-${state.mode.name}'),
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            IconButton(
                              key: const ValueKey<String>('lock-back-button'),
                              onPressed: state.isBusy
                                  ? null
                                  : () => bloc.add(const TerminalLockKeypadHidden()),
                              tooltip: 'Back',
                              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                              icon: const Icon(
                                LucideIcons.arrowLeft,
                                color: PosColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: Spacing.xs),
                            Expanded(
                              child: Text(
                                state.mode == TerminalLockMode.ownerUnlock
                                    ? 'Owner Unlock'
                                    : 'Supervisor Takeover',
                                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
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
                                'Reassigns active shift operator and records an '
                                'audit entry for this takeover.',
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
                            onDigitPressed: (digit) => bloc.add(TerminalLockPinDigitPressed(digit)),
                            onBackspace: () => bloc.add(const TerminalLockPinBackspacePressed()),
                            onClear: () => bloc.add(const TerminalLockPinCleared()),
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
                              ? () => bloc.add(const TerminalLockPinSubmitted())
                              : null,
                        ),
                      ],
                    );

              return ModalSheet(
                title: 'Terminal Locked',
                isBlocking: true,
                showCloseButton: false,
                maxWidth: 480,
                child: SmoothStepSwitcher(child: stepChild),
              );
            },
          );
        },
      ),
    );
  }
}
