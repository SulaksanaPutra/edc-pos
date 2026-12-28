import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';

final class SupervisorElevationResult extends Equatable {
  const SupervisorElevationResult({
    required this.supervisorId,
    required this.supervisorName,
    required this.reasonCode,
    this.refundAmountMinor,
    this.velocityReauthConfirmed = false,
  });

  final String supervisorId;
  final String supervisorName;
  final StructuredReasonCode reasonCode;
  final int? refundAmountMinor;
  final bool velocityReauthConfirmed;

  @override
  List<Object?> get props => <Object?>[
    supervisorId,
    supervisorName,
    reasonCode,
    refundAmountMinor,
    velocityReauthConfirmed,
  ];
}
