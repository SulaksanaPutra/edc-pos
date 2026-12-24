import 'package:aegistill_mpos/features/boot_shift/application/supervisor_override_payload.dart';
import 'package:equatable/equatable.dart';

/// Outcome of verifying a signed single-use Supervisor Override QR payload.
final class OverrideVerificationResult extends Equatable {
  const OverrideVerificationResult({required this.isValid, this.payload, this.failureReason});

  final bool isValid;
  final SupervisorOverridePayload? payload;
  final String? failureReason;

  @override
  List<Object?> get props => <Object?>[isValid, payload, failureReason];
}
