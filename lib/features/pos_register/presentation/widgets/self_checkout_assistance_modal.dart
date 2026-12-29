import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/filter_chip.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';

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

  static const List<String> customerReasons = <String>[
    "Item Won't Scan",
    'Payment Help',
    'Anything Else',
  ];

  @override
  State<SelfCheckoutAssistanceModal> createState() => _SelfCheckoutAssistanceModalState();
}

class _SelfCheckoutAssistanceModalState extends State<SelfCheckoutAssistanceModal> {
  final ValueNotifier<String> _selectedReason = ValueNotifier<String>(
    SelfCheckoutAssistanceModal.customerReasons.first,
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

  void _sendRequest() {
    widget.onRequestHelp(_selectedReason.value);
    _helpSent.value = true;
    _startRecallCountdown();
  }

  @override
  Widget build(BuildContext context) {
    return ModalSheet(
      title: 'Attendant Assistance Needed',
      maxWidth: 500,
      onClose: widget.onCancel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Center(
            child: IconBadge(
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
                    const CalloutBanner(
                      key: ValueKey<String>('assistance-notified-banner'),
                      tone: CalloutTone.success,
                      title: 'Help Is on the Way',
                      message: 'An attendant has been notified. Please wait here.',
                      isLiveRegion: true,
                    ),
                    const SizedBox(height: Spacing.md),
                    ValueListenableBuilder<int>(
                      valueListenable: _remainingSeconds,
                      builder: (context, remaining, _) {
                        final canRecall = remaining <= 0;
                        return PrimaryButton(
                          key: const ValueKey<String>('assistance-recall-btn'),
                          label: canRecall
                              ? 'Call Store Attendant Again'
                              : 'Call Again in ${remaining}s',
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
                    'Tell us what you need help with.',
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
                          for (final reason in SelfCheckoutAssistanceModal.customerReasons)
                            PosFilterChip(
                              key: ValueKey<String>('assistance-reason-$reason'),
                              label: reason,
                              selected: selectedReason == reason,
                              size: PosFilterChipSize.compact,
                              onSelected: (_) => _selectedReason.value = reason,
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: Spacing.lg),
                  PrimaryButton(
                    key: const ValueKey<String>('assistance-notify-btn'),
                    label: 'Call Store Attendant',
                    onPressed: _sendRequest,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: Spacing.md),
          const Divider(height: 1, color: PosColors.outlineVariant),
          const SizedBox(height: Spacing.md),
          SecondaryButton(
            key: const ValueKey<String>('assistance-attendant-unlock-btn'),
            label: 'Staff Login',
            leadingIcon: LucideIcons.lockOpen,
            onPressed: widget.onAttendantUnlock,
          ),
          if (widget.onCancel != null) ...<Widget>[
            const SizedBox(height: Spacing.sm),
            TextButton(
              key: const ValueKey<String>('assistance-cancel-btn'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: PosColors.onSurfaceVariant,
              ),
              onPressed: widget.onCancel,
              child: const Text('Return to Basket'),
            ),
          ],
        ],
      ),
    );
  }
}
