import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';

ExceptionEvent unresolvedPaymentReview({
  required String id,
  required PaymentLeg leg,
  required int createdAtServerMs,
  String? supervisorId,
}) => ExceptionEvent(
  id: id,
  type: ExceptionType.stuckCompensation,
  orderId: leg.orderId,
  paymentLegId: leg.id,
  gatewayRef: leg.edcReference ?? leg.idempotencyKey,
  amountMinor: leg.amountMinor,
  status: ExceptionStatus.open,
  reasonCode: StructuredReasonCode.bootRecoveryDeferred,
  resolvedBySupervisorId: supervisorId,
  createdAtServerMs: createdAtServerMs,
);
