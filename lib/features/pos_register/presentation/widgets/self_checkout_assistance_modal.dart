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
    this.onCancel,
  });

  final ValueChanged<String> onRequestHelp;
  final VoidCallback onAttendantUnlock;
  final bool initialRequested;
  final VoidCallback? onCancel;

  static const List<String> customerReasons = <String>[
    "Item Won't Scan",
    'Remove an Item',
    'Payment Question',
    'Other Help',
  ];

  @override
  State<SelfCheckoutAssistanceModal> createState() => _SelfCheckoutAssistanceModalState();
}

class _SelfCheckoutAssistanceModalState extends State<SelfCheckoutAssistanceModal> {
  final ValueNotifier<String> _selectedReason = ValueNotifier<String>(
    SelfCheckoutAssistanceModal.customerReasons.first,
  );
  final ValueNotifier<bool> _helpSent = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _helpSent.value = widget.initialRequested;
  }

  @override
  void dispose() {
    _selectedReason.dispose();
    _helpSent.dispose();
    super.dispose();
  }

  void _sendRequest() {
    widget.onRequestHelp(_selectedReason.value);
    _helpSent.value = true;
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
            ),
          ),
          const SizedBox(height: Spacing.md),
          ValueListenableBuilder<bool>(
            valueListenable: _helpSent,
            builder: (context, helpSent, _) {
              if (helpSent) {
                return const CalloutBanner(
                  key: ValueKey<String>('assistance-notified-banner'),
                  tone: CalloutTone.success,
                  title: 'Help Is on the Way',
                  message:
                      'A store attendant has been notified and will be right with you. Please stay at this kiosk.',
                  isLiveRegion: true,
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Let us know how we can help, and a store attendant will come right over.',
                    style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Spacing.md),
                  ValueListenableBuilder<String>(
                    valueListenable: _selectedReason,
                    builder: (context, selectedReason, _) {
                      return Wrap(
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
            label: 'Staff Login / Attendant Unlock',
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
