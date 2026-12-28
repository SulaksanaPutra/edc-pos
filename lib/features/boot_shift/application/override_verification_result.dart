import 'package:equatable/equatable.dart';
import 'package:pos/features/boot_shift/application/supervisor_override_payload.dart';

final class OverrideVerificationResult extends Equatable {
  const OverrideVerificationResult({required this.isValid, this.payload, this.failureReason});

  final bool isValid;
  final SupervisorOverridePayload? payload;
  final String? failureReason;

  @override
  List<Object?> get props => <Object?>[isValid, payload, failureReason];
}
