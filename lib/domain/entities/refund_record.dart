import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

final class RefundRecord extends Equatable {
  const RefundRecord({
    required this.id,
    required this.orderId,
    required this.paymentLegId,
    required this.idempotencyKey,
    required this.amountMinor,
    required this.reasonCode,
    required this.authorizedBySupervisorId,
    required this.gatewayRefundRef,
    required this.createdAtServerMs,
  });

  factory RefundRecord.fromJson(Map<String, Object?> json, Currency currency) {
    return RefundRecord(
      id: _req<String>(json, 'id'),
      orderId: _req<String>(json, 'orderId'),
      paymentLegId: _opt<String>(json, 'paymentLegId'),
      idempotencyKey: _req<String>(json, 'idempotencyKey'),
      amountMinor: Money(_req<int>(json, 'amountMinor'), currency),
      reasonCode: StructuredReasonCode.fromWireValue(_req<String>(json, 'reasonCode')),
      authorizedBySupervisorId: _req<String>(json, 'authorizedBySupervisorId'),
      gatewayRefundRef: _opt<String>(json, 'gatewayRefundRef'),
      createdAtServerMs: _req<int>(json, 'createdAtServerMs'),
    );
  }

  final String id;
  final String orderId;
  final String? paymentLegId;
  final String idempotencyKey;
  final Money amountMinor;
  final StructuredReasonCode reasonCode;
  final String authorizedBySupervisorId;
  final String? gatewayRefundRef;
  final int createdAtServerMs;

  RefundRecord copyWith({
    String? id,
    String? orderId,
    String? paymentLegId,
    String? idempotencyKey,
    Money? amountMinor,
    StructuredReasonCode? reasonCode,
    String? authorizedBySupervisorId,
    String? gatewayRefundRef,
    int? createdAtServerMs,
  }) {
    return RefundRecord(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      paymentLegId: paymentLegId ?? this.paymentLegId,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      amountMinor: amountMinor ?? this.amountMinor,
      reasonCode: reasonCode ?? this.reasonCode,
      authorizedBySupervisorId: authorizedBySupervisorId ?? this.authorizedBySupervisorId,
      gatewayRefundRef: gatewayRefundRef ?? this.gatewayRefundRef,
      createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'orderId': orderId,
      'paymentLegId': paymentLegId,
      'idempotencyKey': idempotencyKey,
      'amountMinor': amountMinor.minor,
      'reasonCode': reasonCode.wireValue,
      'authorizedBySupervisorId': authorizedBySupervisorId,
      'gatewayRefundRef': gatewayRefundRef,
      'createdAtServerMs': createdAtServerMs,
    };
  }

  @override
  List<Object?> get props {
    return <Object?>[
      id,
      orderId,
      paymentLegId,
      idempotencyKey,
      amountMinor,
      reasonCode,
      authorizedBySupervisorId,
      gatewayRefundRef,
      createdAtServerMs,
    ];
  }
}

T? _opt<T>(Map<String, Object?> json, String key) => json[key] == null ? null : _req<T>(json, key);

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
