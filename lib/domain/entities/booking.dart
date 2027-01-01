import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/domain/entities/booking_line_item.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/domain/value_objects/currency.dart';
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
    this.creditMinor,
  });

  factory Booking.fromJson(Map<String, Object?> json, Currency currency) {
    final bookingCode = _req<String>(json, 'bookingCode').trim().toUpperCase();
    final guestName = _req<String>(json, 'guestName').trim();
    if (bookingCode.isEmpty) {
      throw const FormatException('Missing or invalid bookingCode');
    }
    if (guestName.isEmpty) {
      throw const FormatException('Missing or invalid guestName');
    }
    final totalAmountMinor = _req<int>(json, 'totalAmountMinor');
    final paidAmountMinor = _opt<int>(json, 'paidAmountMinor') ?? 0;
    final remainingRaw = _opt<int>(json, 'remainingBalanceMinor');
    final computedRemaining = totalAmountMinor - paidAmountMinor;
    final remainingBalanceMinor = remainingRaw ?? (computedRemaining > 0 ? computedRemaining : 0);
    final creditMinor = _opt<int>(json, 'creditMinor');
    if (totalAmountMinor < 0 ||
        paidAmountMinor < 0 ||
        remainingBalanceMinor < 0 ||
        (creditMinor ?? 0) < 0) {
      throw const FormatException('Booking amounts must not be negative');
    }
    final statusRaw = _req<String>(json, 'status').trim();
    if (statusRaw.isEmpty) {
      throw const FormatException('Missing or invalid status');
    }
    final items = (_opt<List<Object?>>(json, 'items') ?? const <Object?>[])
        .map((entry) => _parseItem(entry, currency))
        .toList(growable: false);

    return Booking(
      bookingCode: bookingCode,
      guestName: guestName,
      totalAmountMinor: Money(totalAmountMinor, currency),
      paidAmountMinor: Money(paidAmountMinor, currency),
      remainingBalanceMinor: Money(remainingBalanceMinor, currency),
      status: BookingStatus.fromWireValue(statusRaw),
      items: items,
      scheduledTimeLabel: _optNonEmptyString(json, 'scheduledTimeLabel'),
      notes: _optNonEmptyString(json, 'notes'),
      creditMinor: creditMinor == null ? null : Money(creditMinor, currency),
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
  final Money? creditMinor;

  bool get hasBalanceDue => remainingBalanceMinor.isPositive && status.canCheckIn;
  bool get isReadyForFreeCheckIn => remainingBalanceMinor.isZero && status.canCheckIn;

  bool get hasCredit => (creditMinor?.isPositive ?? false) && isReadyForFreeCheckIn;
  Money get availableForBillMinor => hasCredit ? creditMinor ?? paidAmountMinor : paidAmountMinor;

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
      creditMinor: creditMinor,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'bookingCode': bookingCode,
    'guestName': guestName,
    'totalAmountMinor': totalAmountMinor.minor,
    'paidAmountMinor': paidAmountMinor.minor,
    'remainingBalanceMinor': remainingBalanceMinor.minor,
    'status': status.wireValue,
    'items': items.map((item) => item.toJson()).toList(growable: false),
    'scheduledTimeLabel': scheduledTimeLabel,
    'notes': notes,
    'creditMinor': creditMinor?.minor,
  };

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
    creditMinor,
  ];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}

BookingLineItem _parseItem(Object? entry, Currency currency) {
  if (entry is Map<Object?, Object?>) {
    return BookingLineItem.fromJson(
      entry.map((key, value) => MapEntry<String, Object?>(key.toString(), value)),
      currency,
    );
  }
  throw const FormatException('Invalid booking item');
}

T? _opt<T>(Map<String, Object?> json, String key) => json[key] == null ? null : _req<T>(json, key);

String? _optNonEmptyString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return null;
}
