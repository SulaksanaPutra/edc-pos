import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/context/register_capability_context.dart';
import 'package:pos/core/capabilities/contracts/register_header_action_capability.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/register/presentation/widgets/booking_lookup_modal.dart';
import 'package:pos/features/register/presentation/widgets/replace_booking_modal.dart';
import 'package:pos/ports/booking_port.dart';

final class BookingLookupCapability implements RegisterHeaderActionCapability {
  const BookingLookupCapability({required this.bookingPort, this.onCheckInCompleted});

  final BookingPort? bookingPort;
  final Future<void> Function(Booking booking)? onCheckInCompleted;

  @override
  String get id => 'booking_lookup';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{
    AccessMode.cashierAdmin,
    AccessMode.selfCheckout,
  };

  @override
  Key get buttonKey => const ValueKey<String>('pos-booking-lookup-btn');

  @override
  IconData get icon => LucideIcons.qrCode;

  @override
  String label(RegisterCapabilityContext context) => context.copy.bookingNoun;

  @override
  bool isVisible(RegisterCapabilityContext context) => bookingPort != null;

  @override
  void onTrigger(BuildContext buildContext, RegisterCapabilityContext capabilityContext) {
    final port = bookingPort;
    final checkInCompleted = onCheckInCompleted;
    if (port == null) {
      return;
    }
    unawaited(
      BookingLookupModal.show(
        context: buildContext,
        bookingPort: port,
        terminalId: capabilityContext.terminalId,
        onCheckInCompleted: checkInCompleted == null
            ? null
            : (booking) => unawaited(checkInCompleted(booking)),
        onProceedToPayment: (booking) =>
            unawaited(_proceedToPayment(buildContext, capabilityContext, booking)),
      ),
    );
  }

  Future<void> _proceedToPayment(
    BuildContext buildContext,
    RegisterCapabilityContext capabilityContext,
    Booking booking,
  ) async {
    final cart = capabilityContext.cartGateway;
    final current = cart.current.activeBooking;
    if (cart.current.heldBookingCodes.contains(booking.bookingCode)) {
      PosToast.show(
        buildContext,
        message: buildContext.strings.register.bookingAlreadyHeld(booking.bookingCode),
        tone: PosToastTone.warning,
      );
      return;
    }
    final isConfirmed = await ReplaceBookingModal.confirmIfNeeded(
      context: buildContext,
      current: current,
      next: booking,
    );
    if (!isConfirmed) {
      return;
    }
    if (current?.bookingCode != booking.bookingCode) {
      final applied = cart.stream.firstWhere(
        (snapshot) => snapshot.activeBooking?.bookingCode == booking.bookingCode,
      );
      cart.applyBookingCheckIn(booking);
      await applied;
    }
    if (!buildContext.mounted) {
      return;
    }
    if (booking.hasCredit) {
      PosToast.show(
        buildContext,
        message: buildContext.strings.register.creditAdded(booking.guestName),
      );
      return;
    }
    capabilityContext.onCheckoutRequested?.call();
  }
}
