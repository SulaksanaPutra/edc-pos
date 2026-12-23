import 'package:aegistill_mpos/domain/enums/exception_status.dart';
import 'package:aegistill_mpos/domain/enums/exception_type.dart';
import 'package:aegistill_mpos/domain/enums/structured_reason_code.dart';
import 'package:equatable/equatable.dart';

class ExceptionEvent extends Equatable {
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

  factory ExceptionEvent.fromJson(Map<String, dynamic> json) {
    final rawReason = json['reasonCode'] as String?;
    return ExceptionEvent(
      id: json['id'] as String,
      type: ExceptionType.fromWireValue(json['type'] as String),
      orderId: json['orderId'] as String?,
      paymentLegId: json['paymentLegId'] as String?,
      gatewayRef: json['gatewayRef'] as String,
      amountMinor: json['amountMinor'] as int,
      latencyDeltaMs: json['latencyDeltaMs'] as int?,
      status: ExceptionStatus.fromWireValue(json['status'] as String),
      reasonCode: rawReason == null ? null : StructuredReasonCode.fromWireValue(rawReason),
      resolvedBySupervisorId: json['resolvedBySupervisorId'] as String?,
      createdAtServerMs: json['createdAtServerMs'] as int,
      resolvedAtServerMs: json['resolvedAtServerMs'] as int?,
    );
  }

  final String id;
  final ExceptionType type;
  final String? orderId;
  final String? paymentLegId;
  final String gatewayRef;
  final int amountMinor;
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
    int? amountMinor,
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

  Map<String, dynamic> toJson() {
    return <String, Object?>{
      'id': id,
      'type': type.wireValue,
      'orderId': orderId,
      'paymentLegId': paymentLegId,
      'gatewayRef': gatewayRef,
      'amountMinor': amountMinor,
      'latencyDeltaMs': latencyDeltaMs,
      'status': status.wireValue,
      'reasonCode': reasonCode?.wireValue,
      'resolvedBySupervisorId': resolvedBySupervisorId,
      'createdAtServerMs': createdAtServerMs,
      'resolvedAtServerMs': resolvedAtServerMs,
    };
  }

  @override
  List<Object?> get props => <Object?>[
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
