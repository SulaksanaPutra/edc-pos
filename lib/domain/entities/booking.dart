import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/domain/entities/booking_line_item.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/domain/value_objects/money.dart';

@immutable
final class Booking extends Equatable {
  const Booking({
    required this.bookingCode,
    required this.guestName,
    required this.totalAmountMinor,
    required this.paidAmountMinor,
    required this.remainingBalanceMinor,
    required this.status,
    this.items = const <BookingLineItem>[],
    this.scheduledTimeLabel,
    this.notes,
  });

  factory Booking.fromJson(Map<String, Object?> json) {
    final bookingCode = _requireString(json, 'bookingCode').toUpperCase();
    final guestName = _requireString(json, 'guestName');
    final totalAmountMinor = _requireInt(json, 'totalAmountMinor');
    final paidAmountMinor = _optionalInt(json, 'paidAmountMinor') ?? 0;
    final remainingRaw = _optionalInt(json, 'remainingBalanceMinor');
    final computedRemaining = totalAmountMinor - paidAmountMinor;
    final remainingBalanceMinor = remainingRaw ?? (computedRemaining > 0 ? computedRemaining : 0);
    final statusRaw = _requireString(json, 'status');
    final rawItems = json['items'];
    final items = rawItems is List<Object?>
        ? rawItems
              .whereType<Map<Object?, Object?>>()
              .map(
                (entry) => BookingLineItem.fromJson(
                  entry.map((key, value) => MapEntry<String, Object?>(key.toString(), value)),
                ),
              )
              .toList(growable: false)
        : const <BookingLineItem>[];

    return Booking(
      bookingCode: bookingCode,
      guestName: guestName,
      totalAmountMinor: Money(totalAmountMinor >= 0 ? totalAmountMinor : 0),
      paidAmountMinor: Money(paidAmountMinor >= 0 ? paidAmountMinor : 0),
      remainingBalanceMinor: Money(remainingBalanceMinor >= 0 ? remainingBalanceMinor : 0),
      status: BookingStatus.fromWireValue(statusRaw),
      items: items,
      scheduledTimeLabel: _optionalString(json, 'scheduledTimeLabel'),
      notes: _optionalString(json, 'notes'),
    );
  }

  final String bookingCode;
  final String guestName;
  final Money totalAmountMinor;
  final Money paidAmountMinor;
  final Money remainingBalanceMinor;
  final BookingStatus status;
  final List<BookingLineItem> items;
  final String? scheduledTimeLabel;
  final String? notes;

  bool get hasBalanceDue => remainingBalanceMinor.isPositive && status.canCheckIn;
  bool get isReadyForFreeCheckIn => remainingBalanceMinor.isZero && status.canCheckIn;

  Booking copyWith({
    BookingStatus? status,
    Money? paidAmountMinor,
    Money? remainingBalanceMinor,
    List<BookingLineItem>? items,
  }) {
    return Booking(
      bookingCode: bookingCode,
      guestName: guestName,
      totalAmountMinor: totalAmountMinor,
      paidAmountMinor: paidAmountMinor ?? this.paidAmountMinor,
      remainingBalanceMinor: remainingBalanceMinor ?? this.remainingBalanceMinor,
      status: status ?? this.status,
      items: items ?? this.items,
      scheduledTimeLabel: scheduledTimeLabel,
      notes: notes,
    );
  }

  static String _requireString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    throw FormatException('Missing or invalid $key');
  }

  static String? _optionalString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }

  static int _requireInt(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is int) {
      return value;
    }
    throw FormatException('Missing or invalid $key');
  }

  static int? _optionalInt(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is int) {
      return value;
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[
    bookingCode,
    guestName,
    totalAmountMinor,
    paidAmountMinor,
    remainingBalanceMinor,
    status,
    items,
    scheduledTimeLabel,
    notes,
  ];
}
