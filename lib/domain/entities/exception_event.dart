import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

final class ExceptionEvent extends Equatable {
  const ExceptionEvent({
    required this.id,
    required this.type,
    required this.gatewayRef,
    required this.amountMinor,
    required this.status,
    required this.createdAtServerMs,
    this.orderId,
    this.paymentLegId,
    this.latencyDeltaMs,
    this.reasonCode,
    this.resolvedBySupervisorId,
    this.resolvedAtServerMs,
  });

  factory ExceptionEvent.fromJson(Map<String, Object?> json, Currency currency) {
    final rawReason = json['reasonCode'] as String?;
    return ExceptionEvent(
      id: _req<String>(json, 'id'),
      type: ExceptionType.fromWireValue(_req<String>(json, 'type')),
      orderId: json['orderId'] as String?,
      paymentLegId: json['paymentLegId'] as String?,
      gatewayRef: _req<String>(json, 'gatewayRef'),
      amountMinor: Money(_req<int>(json, 'amountMinor'), currency),
      latencyDeltaMs: json['latencyDeltaMs'] as int?,
      status: ExceptionStatus.fromWireValue(_req<String>(json, 'status')),
      reasonCode: rawReason == null ? null : StructuredReasonCode.fromWireValue(rawReason),
      resolvedBySupervisorId: json['resolvedBySupervisorId'] as String?,
      createdAtServerMs: _req<int>(json, 'createdAtServerMs'),
      resolvedAtServerMs: json['resolvedAtServerMs'] as int?,
    );
  }

  final String id;
  final ExceptionType type;
  final String? orderId;
  final String? paymentLegId;
  final String gatewayRef;
  final Money amountMinor;
  final int? latencyDeltaMs;
  final ExceptionStatus status;
  final StructuredReasonCode? reasonCode;
  final String? resolvedBySupervisorId;
  final int createdAtServerMs;
  final int? resolvedAtServerMs;

  ExceptionEvent copyWith({
    String? id,
    ExceptionType? type,
    String? orderId,
    String? paymentLegId,
    String? gatewayRef,
    Money? amountMinor,
    int? latencyDeltaMs,
    ExceptionStatus? status,
    StructuredReasonCode? reasonCode,
    String? resolvedBySupervisorId,
    int? createdAtServerMs,
    int? resolvedAtServerMs,
  }) {
    return ExceptionEvent(
      id: id ?? this.id,
      type: type ?? this.type,
      orderId: orderId ?? this.orderId,
      paymentLegId: paymentLegId ?? this.paymentLegId,
      gatewayRef: gatewayRef ?? this.gatewayRef,
      amountMinor: amountMinor ?? this.amountMinor,
      latencyDeltaMs: latencyDeltaMs ?? this.latencyDeltaMs,
      status: status ?? this.status,
      reasonCode: reasonCode ?? this.reasonCode,
      resolvedBySupervisorId: resolvedBySupervisorId ?? this.resolvedBySupervisorId,
      createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
      resolvedAtServerMs: resolvedAtServerMs ?? this.resolvedAtServerMs,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'type': type.wireValue,
      'orderId': orderId,
      'paymentLegId': paymentLegId,
      'gatewayRef': gatewayRef,
      'amountMinor': amountMinor.minor,
      'latencyDeltaMs': latencyDeltaMs,
      'status': status.wireValue,
      'reasonCode': reasonCode?.wireValue,
      'resolvedBySupervisorId': resolvedBySupervisorId,
      'createdAtServerMs': createdAtServerMs,
      'resolvedAtServerMs': resolvedAtServerMs,
    };
  }

  @override
  List<Object?> get props {
    return <Object?>[
      id,
      type,
      orderId,
      paymentLegId,
      gatewayRef,
      amountMinor,
      latencyDeltaMs,
      status,
      reasonCode,
      resolvedBySupervisorId,
      createdAtServerMs,
      resolvedAtServerMs,
    ];
  }
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
