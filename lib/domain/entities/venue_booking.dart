import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/domain/enums/booking_status.dart';

@immutable
final class VenueBooking extends Equatable {
  const VenueBooking({
    required this.bookingCode,
    required this.guestName,
    required this.tableLabel,
    required this.partySize,
    required this.totalAmountMinor,
    required this.paidAmountMinor,
    required this.remainingBalanceMinor,
    required this.status,
    this.affiliateCode,
    this.affiliateName,
    this.scheduledTimeLabel,
    this.notes,
  });

  factory VenueBooking.fromJson(Map<String, Object?> json) {
    final bookingCode = _requireString(json, 'bookingCode').toUpperCase();
    final guestName = _requireString(json, 'guestName');
    final tableLabel = _requireString(json, 'tableLabel');
    final partySize = _requireInt(json, 'partySize');
    final totalAmountMinor = _requireInt(json, 'totalAmountMinor');
    final paidAmountMinor = _optionalInt(json, 'paidAmountMinor') ?? 0;
    final remainingRaw = _optionalInt(json, 'remainingBalanceMinor');
    final computedRemaining = totalAmountMinor - paidAmountMinor;
    final remainingBalanceMinor = remainingRaw ?? (computedRemaining > 0 ? computedRemaining : 0);
    final statusRaw = _requireString(json, 'status');

    return VenueBooking(
      bookingCode: bookingCode,
      guestName: guestName,
      tableLabel: tableLabel,
      partySize: partySize > 0 ? partySize : 1,
      totalAmountMinor: totalAmountMinor >= 0 ? totalAmountMinor : 0,
      paidAmountMinor: paidAmountMinor >= 0 ? paidAmountMinor : 0,
      remainingBalanceMinor: remainingBalanceMinor >= 0 ? remainingBalanceMinor : 0,
      status: BookingStatus.fromWireValue(statusRaw),
      affiliateCode: _optionalString(json, 'affiliateCode'),
      affiliateName: _optionalString(json, 'affiliateName'),
      scheduledTimeLabel: _optionalString(json, 'scheduledTimeLabel'),
      notes: _optionalString(json, 'notes'),
    );
  }

  final String bookingCode;
  final String guestName;
  final String tableLabel;
  final int partySize;
  final int totalAmountMinor;
  final int paidAmountMinor;
  final int remainingBalanceMinor;
  final BookingStatus status;
  final String? affiliateCode;
  final String? affiliateName;
  final String? scheduledTimeLabel;
  final String? notes;

  bool get hasBalanceDue => remainingBalanceMinor > 0 && status.canCheckIn;
  bool get isReadyForFreeCheckIn => remainingBalanceMinor == 0 && status.canCheckIn;

  VenueBooking copyWith({BookingStatus? status, int? paidAmountMinor, int? remainingBalanceMinor}) {
    return VenueBooking(
      bookingCode: bookingCode,
      guestName: guestName,
      tableLabel: tableLabel,
      partySize: partySize,
      totalAmountMinor: totalAmountMinor,
      paidAmountMinor: paidAmountMinor ?? this.paidAmountMinor,
      remainingBalanceMinor: remainingBalanceMinor ?? this.remainingBalanceMinor,
      status: status ?? this.status,
      affiliateCode: affiliateCode,
      affiliateName: affiliateName,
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
    tableLabel,
    partySize,
    totalAmountMinor,
    paidAmountMinor,
    remainingBalanceMinor,
    status,
    affiliateCode,
    affiliateName,
    scheduledTimeLabel,
    notes,
  ];
}
