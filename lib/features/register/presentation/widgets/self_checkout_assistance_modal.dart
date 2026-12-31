import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_text_button.dart';
import 'package:pos/features/register/application/self_checkout_help_reasons.dart';

class SelfCheckoutAssistanceModal extends StatefulWidget {
  const SelfCheckoutAssistanceModal({
    required this.onRequestHelp,
    required this.onAttendantUnlock,
    super.key,
    this.initialRequested = false,
    this.recallCooldownSeconds = 30,
    this.onCancel,
  });

  final ValueChanged<String> onRequestHelp;
  final VoidCallback onAttendantUnlock;
  final bool initialRequested;
  final int recallCooldownSeconds;
  final VoidCallback? onCancel;

  @override
  State<SelfCheckoutAssistanceModal> createState() => _SelfCheckoutAssistanceModalState();
}

class _SelfCheckoutAssistanceModalState extends State<SelfCheckoutAssistanceModal> {
  final ValueNotifier<String> _selectedReason = ValueNotifier<String>(
    selfCheckoutHelpReasons.first,
  );
  final ValueNotifier<bool> _helpSent = ValueNotifier<bool>(false);
  final ValueNotifier<int> _remainingSeconds = ValueNotifier<int>(0);
  Timer? _recallTimer;

  @override
  void initState() {
    super.initState();
    _helpSent.value = widget.initialRequested;
    if (widget.initialRequested) {
      _startRecallCountdown();
    }
  }

  @override
  void dispose() {
    _recallTimer?.cancel();
    _selectedReason.dispose();
    _helpSent.dispose();
    _remainingSeconds.dispose();
    super.dispose();
  }

  void _startRecallCountdown() {
    _recallTimer?.cancel();
    final seconds = widget.recallCooldownSeconds < 0 ? 0 : widget.recallCooldownSeconds;
    _remainingSeconds.value = seconds;
    if (seconds == 0) {
      return;
    }
    _recallTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final next = _remainingSeconds.value - 1;
      if (next <= 0) {
        _remainingSeconds.value = 0;
        timer.cancel();
      } else {
        _remainingSeconds.value = next;
      }
    });
  }

  String _reasonLabel(BuildContext context, String reason) {
    final strings = context.strings.register;
    if (reason == selfCheckoutHelpReasons[0]) {
      return strings.helpItemWontScan;
    }
    if (reason == selfCheckoutHelpReasons[1]) {
      return strings.helpPayment;
    }
    return strings.helpOther;
  }

  void _sendRequest() {
    widget.onRequestHelp(_selectedReason.value);
    _helpSent.value = true;
    _startRecallCountdown();
  }

  @override
  Widget build(BuildContext context) {
    return PosModalSheet(
      title: context.strings.register.assistanceTitle,
      maxWidth: 500,
      onClose: widget.onCancel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Center(
            child: PosIconBadge(
              icon: LucideIcons.headset,
              size: IconBadgeSize.xl,
              shape: IconBadgeShape.circle,
              animate: true,
              loop: true,
            ),
          ),
          const SizedBox(height: Spacing.md),
          ValueListenableBuilder<bool>(
            valueListenable: _helpSent,
            builder: (context, helpSent, _) {
              if (helpSent) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    PosCalloutBanner(
                      key: const ValueKey<String>('assistance-notified-banner'),
                      tone: CalloutTone.success,
                      title: context.strings.register.helpComingTitle,
                      message: context.strings.register.helpComingMessage,
                      isLiveRegion: true,
                    ),
                    const SizedBox(height: Spacing.md),
                    ValueListenableBuilder<int>(
                      valueListenable: _remainingSeconds,
                      builder: (context, remaining, _) {
                        final canRecall = remaining <= 0;
                        return PosPrimaryButton(
                          key: const ValueKey<String>('assistance-recall-btn'),
                          label: canRecall
                              ? context.strings.register.callAgain
                              : context.strings.register.callAgainIn(remaining),
                          isEnabled: canRecall,
                          onPressed: canRecall ? _sendRequest : null,
                        );
                      },
                    ),
                  ],
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    context.strings.register.helpPrompt,
                    style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Spacing.md),
                  ValueListenableBuilder<String>(
                    valueListenable: _selectedReason,
                    builder: (context, selectedReason, _) {
                      return Wrap(
                        alignment: WrapAlignment.center,
                        spacing: Spacing.sm,
                        runSpacing: Spacing.xs,
                        children: <Widget>[
                          for (final reason in selfCheckoutHelpReasons)
                            PosFilterChip(
                              key: ValueKey<String>('assistance-reason-$reason'),
                              label: _reasonLabel(context, reason),
                              selected: selectedReason == reason,
                              size: PosFilterChipSize.compact,
                              onSelected: (_) => _selectedReason.value = reason,
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: Spacing.lg),
                  PosPrimaryButton(
                    key: const ValueKey<String>('assistance-notify-btn'),
                    label: context.strings.register.callAttendant,
                    onPressed: _sendRequest,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: Spacing.md),
          const Divider(height: 1, color: PosColors.outlineVariant),
          const SizedBox(height: Spacing.md),
          PosSecondaryButton(
            key: const ValueKey<String>('assistance-attendant-unlock-btn'),
            label: context.strings.register.staffLogin,
            leadingIcon: LucideIcons.lockOpen,
            onPressed: widget.onAttendantUnlock,
          ),
          if (widget.onCancel != null) ...<Widget>[
            const SizedBox(height: Spacing.sm),
            PosTextButton(
              key: const ValueKey<String>('assistance-cancel-btn'),
              foregroundColor: PosColors.onSurfaceVariant,
              onPressed: widget.onCancel,
              label: context.strings.register.returnToBasket,
            ),
          ],
        ],
      ),
    );
  }
}
