import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/booking.dart';

final class RegisterCartSnapshot extends Equatable {
  const RegisterCartSnapshot({
    required this.isEmpty,
    required this.subtotalMinor,
    required this.discountMinor,
    required this.heldOrdersCount,
    this.appliedCoupon,
    this.activeBooking,
    this.heldBookingCodes = const <String>{},
  });

  final bool isEmpty;
  final int subtotalMinor;
  final int discountMinor;
  final int heldOrdersCount;
  final AppliedCoupon? appliedCoupon;
  final Booking? activeBooking;
  final Set<String> heldBookingCodes;

  @override
  List<Object?> get props => <Object?>[
    isEmpty,
    subtotalMinor,
    discountMinor,
    heldOrdersCount,
    appliedCoupon,
    activeBooking,
    heldBookingCodes,
  ];
}
