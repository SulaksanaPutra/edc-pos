import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/reseller_sale_status.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

final class ResellerSale extends Equatable {
  const ResellerSale({
    required this.bookingCode,
    required this.guestName,
    required this.scheduledTimeLabel,
    required this.soldAtMs,
    required this.amountMinor,
    required this.paidAmountMinor,
    required this.refundedMinor,
    required this.commissionMinor,
    required this.commissionPendingMinor,
    required this.commissionReversedMinor,
    required this.status,
  });

  factory ResellerSale.fromJson(Map<String, Object?> json, Currency currency) => ResellerSale(
    bookingCode: _req<String>(json, 'bookingCode'),
    guestName: _req<String>(json, 'guestName'),
    scheduledTimeLabel: _req<String>(json, 'scheduledTimeLabel'),
    soldAtMs: _req<int>(json, 'soldAtMs'),
    amountMinor: _amount(json, 'amountMinor', currency),
    paidAmountMinor: _amount(json, 'paidAmountMinor', currency),
    refundedMinor: _amount(json, 'refundedMinor', currency),
    commissionMinor: _amount(json, 'commissionMinor', currency),
    commissionPendingMinor: _amount(json, 'commissionPendingMinor', currency),
    commissionReversedMinor: _amount(json, 'commissionReversedMinor', currency),
    status: ResellerSaleStatus.fromWireValue(_req<String>(json, 'status')),
  );

  final String bookingCode;
  final String guestName;
  final String scheduledTimeLabel;
  final int soldAtMs;
  final Money amountMinor;
  final Money paidAmountMinor;
  final Money refundedMinor;
  final Money commissionMinor;
  final Money commissionPendingMinor;
  final Money commissionReversedMinor;
  final ResellerSaleStatus status;

  Map<String, Object?> toJson() => <String, Object?>{
    'bookingCode': bookingCode,
    'guestName': guestName,
    'scheduledTimeLabel': scheduledTimeLabel,
    'soldAtMs': soldAtMs,
    'amountMinor': amountMinor.minor,
    'paidAmountMinor': paidAmountMinor.minor,
    'refundedMinor': refundedMinor.minor,
    'commissionMinor': commissionMinor.minor,
    'commissionPendingMinor': commissionPendingMinor.minor,
    'commissionReversedMinor': commissionReversedMinor.minor,
    'status': status.wireValue,
  };

  @override
  List<Object?> get props => <Object?>[
    bookingCode,
    guestName,
    scheduledTimeLabel,
    soldAtMs,
    amountMinor,
    paidAmountMinor,
    refundedMinor,
    commissionMinor,
    commissionPendingMinor,
    commissionReversedMinor,
    status,
  ];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}

Money _amount(Map<String, Object?> json, String key, Currency currency) {
  final minor = _req<int>(json, key);
  if (minor < 0) {
    throw FormatException('$key must not be negative');
  }
  return Money(minor, currency);
}
