import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';

final class ReversalApproval extends Equatable {
  const ReversalApproval({required this.supervisorId, required this.reasonCode});

  final String supervisorId;
  final StructuredReasonCode reasonCode;

  @override
  List<Object?> get props => <Object?>[supervisorId, reasonCode];
}
