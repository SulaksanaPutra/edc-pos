import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';

final class OrderVoid extends Equatable {
  const OrderVoid({
    required this.id,
    required this.orderId,
    required this.idempotencyKey,
    required this.reasonCode,
    required this.authorizedBySupervisorId,
    required this.createdAtServerMs,
    this.gatewayRefsByLegId = const <String, String>{},
  });

  final String id;
  final String orderId;
  final String idempotencyKey;
  final StructuredReasonCode reasonCode;
  final String authorizedBySupervisorId;
  final int createdAtServerMs;
  final Map<String, String> gatewayRefsByLegId;

  @override
  List<Object?> get props => <Object?>[
    id,
    orderId,
    idempotencyKey,
    reasonCode,
    authorizedBySupervisorId,
    createdAtServerMs,
    gatewayRefsByLegId,
  ];
}
