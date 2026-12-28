import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:flutter/material.dart';

/// Customer-facing Assistance Mode modal with a gated Staff / Attendant Unlock trigger.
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
    return AegisModalSheet(
      title: 'Attendant Assistance Needed',
      maxWidth: 500,
      onClose: widget.onCancel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Center(
            child: AegisIconBadge(
              icon: Icons.support_agent_rounded,
              size: AegisIconBadgeSize.xl,
              shape: AegisIconBadgeShape.circle,
            ),
          ),
          const SizedBox(height: AegisSpacing.md),
          ValueListenableBuilder<bool>(
            valueListenable: _helpSent,
            builder: (context, helpSent, _) {
              if (helpSent) {
                return const AegisCalloutBanner(
                  key: ValueKey<String>('assistance-notified-banner'),
                  tone: AegisCalloutTone.success,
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
                    style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AegisSpacing.md),
                  ValueListenableBuilder<String>(
                    valueListenable: _selectedReason,
                    builder: (context, selectedReason, _) {
                      return Wrap(
                        spacing: AegisSpacing.sm,
                        runSpacing: AegisSpacing.xs,
                        children: <Widget>[
                          for (final reason in SelfCheckoutAssistanceModal.customerReasons)
                            AegisFilterChip(
                              key: ValueKey<String>('assistance-reason-$reason'),
                              label: reason,
                              selected: selectedReason == reason,
                              size: AegisFilterChipSize.compact,
                              onSelected: (_) => _selectedReason.value = reason,
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AegisSpacing.lg),
                  AegisPrimaryButton(
                    key: const ValueKey<String>('assistance-notify-btn'),
                    label: 'Call Store Attendant',
                    onPressed: _sendRequest,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AegisSpacing.md),
          const Divider(height: 1, color: AegisColors.outlineVariant),
          const SizedBox(height: AegisSpacing.md),
          AegisSecondaryButton(
            key: const ValueKey<String>('assistance-attendant-unlock-btn'),
            label: 'Staff Login / Attendant Unlock',
            leadingIcon: Icons.lock_open_rounded,
            onPressed: widget.onAttendantUnlock,
          ),
          if (widget.onCancel != null) ...<Widget>[
            const SizedBox(height: AegisSpacing.sm),
            TextButton(
              key: const ValueKey<String>('assistance-cancel-btn'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AegisColors.onSurfaceVariant,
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
