import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_state.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_booking_card.dart';

class ResellerBookingCreatedModal extends StatelessWidget {
  const ResellerBookingCreatedModal({required this.booking, super.key});

  final Booking booking;

  static Future<void> show(BuildContext context, Booking booking) => PosModalSheet.present<void>(
    context: context,
    builder: (_) => ResellerBookingCreatedModal(booking: booking),
  );

  @override
  Widget build(BuildContext context) => PosModalSheet(
    title: context.strings.reseller.bookingCreated,
    footer: PosPrimaryButton(
      key: const ValueKey<String>('reseller-booking-created-done'),
      label: context.strings.receipt.startNewSale,
      onPressed: () => Navigator.of(context).pop(),
    ),
    child: ResellerBookingCard(
      guestName: booking.guestName,
      scheduledTimeLabel: booking.scheduledTimeLabel ?? '',
      state: ResellerBookingState(booking: booking),
    ),
  );
}
