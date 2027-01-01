import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

final class ResellerBookingRequest extends Equatable {
  const ResellerBookingRequest({
    required this.guestName,
    required this.scheduledAtMs,
    required this.scheduledTimeLabel,
    required this.totalMinor,
    required this.paymentPlan,
    required this.dueNowMinor,
    this.note,
  });

  factory ResellerBookingRequest.fromJson(Map<String, Object?> json, Currency currency) =>
      ResellerBookingRequest(
        guestName: _req<String>(json, 'guestName'),
        scheduledAtMs: _req<int>(json, 'scheduledAtMs'),
        scheduledTimeLabel: _req<String>(json, 'scheduledTimeLabel'),
        totalMinor: Money(_req<int>(json, 'totalMinor'), currency),
        paymentPlan: ResellerPaymentPlan.fromWireValue(_req<String>(json, 'paymentPlan')),
        dueNowMinor: Money(_req<int>(json, 'dueNowMinor'), currency),
        note: json['note'] == null ? null : _req<String>(json, 'note'),
      );

  final String guestName;
  final int scheduledAtMs;
  final String scheduledTimeLabel;
  final Money totalMinor;
  final ResellerPaymentPlan paymentPlan;
  final Money dueNowMinor;
  final String? note;

  Money get dueAtCheckInMinor => totalMinor - dueNowMinor;

  Map<String, Object?> toJson() => <String, Object?>{
    'guestName': guestName,
    'scheduledAtMs': scheduledAtMs,
    'scheduledTimeLabel': scheduledTimeLabel,
    'totalMinor': totalMinor.minor,
    'paymentPlan': paymentPlan.wireValue,
    'dueNowMinor': dueNowMinor.minor,
    'note': note,
  };

  @override
  List<Object?> get props => <Object?>[
    guestName,
    scheduledAtMs,
    scheduledTimeLabel,
    totalMinor,
    paymentPlan,
    dueNowMinor,
    note,
  ];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
