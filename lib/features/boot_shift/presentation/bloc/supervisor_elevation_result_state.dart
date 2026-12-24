import 'package:aegistill_mpos/domain/enums/structured_reason_code.dart';
import 'package:equatable/equatable.dart';

/// Authorized outcome returned by `SupervisorElevationModal`.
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
