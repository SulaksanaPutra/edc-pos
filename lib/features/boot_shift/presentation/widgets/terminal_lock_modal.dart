import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/notice_text.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_icon_button.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_pin_dots.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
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
    return PosModalSheet.present<void>(
      context: context,
      isBlocking: true,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<TerminalLockBloc>.value(value: lockBloc),
          BlocProvider<PinLockoutBloc>.value(value: lockoutBloc),
        ],
        child: TerminalLockModal(
          activeOwnerName: activeOwnerName,
          terminalId: terminalId,
          onScanSupervisorOverrideQr: onScanSupervisorOverrideQr,
          onUnlocked: onUnlocked,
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
                          child: PosIconBadge(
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
                          context.strings.bootShift.chooseUnlock,
                          textAlign: TextAlign.center,
                          style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                        ),
                        const SizedBox(height: Spacing.xl),
                        PosPrimaryButton(
                          key: const ValueKey<String>('lock-mode-owner'),
                          label: context.strings.bootShift.ownerUnlock,
                          onPressed: () => bloc.add(
                            const TerminalLockModeSelected(TerminalLockMode.ownerUnlock),
                          ),
                        ),
                        const SizedBox(height: Spacing.sm),
                        PosSecondaryButton(
                          key: const ValueKey<String>('lock-mode-supervisor'),
                          label: context.strings.bootShift.supervisorTakeover,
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
                            PosIconButton(
                              key: const ValueKey<String>('lock-back-button'),
                              onPressed: state.isBusy
                                  ? null
                                  : () => bloc.add(const TerminalLockKeypadHidden()),
                              tooltip: context.strings.common.back,
                              icon: LucideIcons.arrowLeft,
                              color: PosColors.onSurfaceVariant,
                            ),
                            const SizedBox(width: Spacing.xs),
                            Expanded(
                              child: Text(
                                state.mode == TerminalLockMode.ownerUnlock
                                    ? context.strings.bootShift.ownerUnlock
                                    : context.strings.bootShift.supervisorTakeover,
                                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        if (state.mode == TerminalLockMode.supervisorTakeover) ...<Widget>[
                          const SizedBox(height: Spacing.sm),
                          PosCalloutBanner(
                            key: const ValueKey<String>('takeover-audit-banner'),
                            tone: CalloutTone.warning,
                            title: context.strings.bootShift.supervisorTakeover,
                            message: context.strings.bootShift.takeoverMessage,
                          ),
                        ],
                        const SizedBox(height: Spacing.md),
                        Center(
                          child: PosPinDots(
                            enteredLength: state.enteredPin.length,
                            hasError: state.errorMessage != null,
                            errorMessage: context.strings.notices.maybeText(state.errorMessage),
                            shakeKey: state.shakeKey,
                          ),
                        ),
                        const SizedBox(height: Spacing.md),
                        Center(
                          child: PosNumericKeypad(
                            onDigitPressed: (digit) => bloc.add(TerminalLockPinDigitPressed(digit)),
                            onBackspace: () => bloc.add(const TerminalLockPinBackspacePressed()),
                            onClear: () => bloc.add(const TerminalLockPinCleared()),
                          ),
                        ),
                        const SizedBox(height: Spacing.md),
                        PosPrimaryButton(
                          key: const ValueKey<String>('terminal-unlock-submit'),
                          label: state.mode == TerminalLockMode.ownerUnlock
                              ? context.strings.bootShift.unlockTerminal
                              : context.strings.bootShift.authorizeTakeover,
                          isLoading: state.isBusy,
                          onPressed: state.isPinComplete && !state.isBusy
                              ? () => bloc.add(const TerminalLockPinSubmitted())
                              : null,
                        ),
                      ],
                    );

              return PosModalSheet(
                title: context.strings.bootShift.terminalLocked,
                isBlocking: true,
                showCloseButton: false,
                maxWidth: 480,
                child: PosSmoothStepSwitcher(child: stepChild),
              );
            },
          );
        },
      ),
    );
  }
}
