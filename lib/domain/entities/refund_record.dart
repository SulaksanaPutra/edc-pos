import 'package:aegistill_mpos/domain/enums/structured_reason_code.dart';
import 'package:equatable/equatable.dart';

class RefundRecord extends Equatable {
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

  factory RefundRecord.fromJson(Map<String, dynamic> json) {
    return RefundRecord(
      id: json['id'] as String,
      orderId: json['orderId'] as String,
      paymentLegId: json['paymentLegId'] as String,
      idempotencyKey: json['idempotencyKey'] as String,
      amountMinor: json['amountMinor'] as int,
      reasonCode: StructuredReasonCode.fromWireValue(json['reasonCode'] as String),
      authorizedBySupervisorId: json['authorizedBySupervisorId'] as String,
      gatewayRefundRef: json['gatewayRefundRef'] as String,
      createdAtServerMs: json['createdAtServerMs'] as int,
    );
  }

  final String id;
  final String orderId;
  final String paymentLegId;
  final String idempotencyKey;
  final int amountMinor;
  final StructuredReasonCode reasonCode;
  final String authorizedBySupervisorId;
  final String gatewayRefundRef;
  final int createdAtServerMs;

  RefundRecord copyWith({
    String? id,
    String? orderId,
    String? paymentLegId,
    String? idempotencyKey,
    int? amountMinor,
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

  Map<String, dynamic> toJson() {
    return <String, Object?>{
      'id': id,
      'orderId': orderId,
      'paymentLegId': paymentLegId,
      'idempotencyKey': idempotencyKey,
      'amountMinor': amountMinor,
      'reasonCode': reasonCode.wireValue,
      'authorizedBySupervisorId': authorizedBySupervisorId,
      'gatewayRefundRef': gatewayRefundRef,
      'createdAtServerMs': createdAtServerMs,
    };
  }

  @override
  List<Object?> get props => <Object?>[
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
