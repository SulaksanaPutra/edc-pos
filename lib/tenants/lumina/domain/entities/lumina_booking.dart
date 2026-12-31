import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/booking_line_item.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

@immutable
final class LuminaBooking extends Equatable {
  const LuminaBooking({
    required this.code,
    required this.clientName,
    required this.stylistName,
    required this.serviceName,
    required this.timeSlot,
    required this.price,
    required this.statusLabel,
  });

  factory LuminaBooking.fromJson(Map<String, Object?> json, Currency currency) {
    final code = _req<String>(json, 'code').trim().toUpperCase();
    final clientName = _req<String>(json, 'clientName').trim();
    final stylistName = _req<String>(json, 'stylistName').trim();
    final serviceName = _req<String>(json, 'serviceName').trim();
    final timeSlot = _req<String>(json, 'timeSlot').trim();
    final priceMinor = _req<int>(json, 'priceMinor');
    final statusLabel = _req<String>(json, 'statusLabel').trim();
    if (code.isEmpty ||
        clientName.isEmpty ||
        serviceName.isEmpty ||
        statusLabel.isEmpty ||
        priceMinor < 0) {
      throw const FormatException('Invalid Lumina booking payload');
    }
    return LuminaBooking(
      code: code,
      clientName: clientName,
      stylistName: stylistName,
      serviceName: serviceName,
      timeSlot: timeSlot,
      price: Money(priceMinor, currency),
      statusLabel: statusLabel,
    );
  }

  final String code;
  final String clientName;
  final String stylistName;
  final String serviceName;
  final String timeSlot;
  final Money price;
  final String statusLabel;

  static const Set<String> _payableStatuses = <String>{'arrived', 'confirmed'};

  static bool isCheckedInStatus(String statusLabel) =>
      statusLabel.trim().toLowerCase() == 'checked in';

  bool get canCheckIn => _payableStatuses.contains(statusLabel.toLowerCase());
  bool get hasBalanceDue => canCheckIn && price.isPositive;
  bool get isReadyForFreeCheckIn => canCheckIn && price.isZero;

  Booking toBooking() => Booking(
    bookingCode: code,
    guestName: clientName,
    totalAmountMinor: price,
    paidAmountMinor: Money.zero(price.currency),
    remainingBalanceMinor: price,
    status: BookingStatus.pendingPayment,
    items: <BookingLineItem>[
      BookingLineItem(
        sku: code,
        name: stylistName.isEmpty ? serviceName : '$serviceName ($stylistName)',
        unitPriceMinor: price,
        quantity: 1,
      ),
    ],
    scheduledTimeLabel: timeSlot,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'code': code,
    'clientName': clientName,
    'stylistName': stylistName,
    'serviceName': serviceName,
    'timeSlot': timeSlot,
    'priceMinor': price.minor,
    'statusLabel': statusLabel,
  };

  @override
  List<Object?> get props => <Object?>[
    code,
    clientName,
    stylistName,
    serviceName,
    timeSlot,
    price,
    statusLabel,
  ];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
