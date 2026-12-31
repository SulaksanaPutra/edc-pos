import 'package:flutter/material.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/domain/entities/booking.dart';

class ReplaceBookingModal extends StatelessWidget {
  const ReplaceBookingModal({
    required this.currentGuestName,
    required this.nextGuestName,
    required this.onKeep,
    required this.onReplace,
    super.key,
  });

  final String currentGuestName;
  final String nextGuestName;
  final VoidCallback onKeep;
  final VoidCallback onReplace;

  static Future<bool> confirmIfNeeded({
    required BuildContext context,
    required Booking? current,
    required Booking next,
  }) async {
    if (current == null || current.bookingCode == next.bookingCode) {
      return true;
    }
    final isReplacing = await PosModalSheet.present<bool>(
      context: context,
      builder: (dialogContext) => ReplaceBookingModal(
        currentGuestName: current.guestName,
        nextGuestName: next.guestName,
        onKeep: () => Navigator.of(dialogContext).pop(false),
        onReplace: () => Navigator.of(dialogContext).pop(true),
      ),
    );
    return isReplacing ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.bookingList;
    final noun = context.posCopy.bookingNoun;
    return PosModalSheet(
      maxWidth: 480,
      title: strings.replaceTitle(noun),
      onClose: onKeep,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            strings.replaceMessage(currentGuestName, noun),
            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
          const SizedBox(height: Spacing.lg),
          PosPrimaryButton(
            key: const ValueKey<String>('booking-replace-keep-btn'),
            label: strings.keepCurrent(currentGuestName),
            onPressed: onKeep,
          ),
          const SizedBox(height: Spacing.sm),
          PosSecondaryButton(
            key: const ValueKey<String>('booking-replace-confirm-btn'),
            label: strings.replaceWith(nextGuestName),
            onPressed: onReplace,
          ),
        ],
      ),
    );
  }
}
