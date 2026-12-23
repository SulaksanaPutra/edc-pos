import 'package:aegistill_mpos/domain/fsm/reversal_action.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Immutable validation result returned by `RefundVoidGuard`.
@immutable
final class ReversalValidationResult extends Equatable {
  const ReversalValidationResult._({
    required this.isAllowed,
    required this.action,
    this.errorCode,
    this.reason,
  });

  const ReversalValidationResult.allowed({required ReversalAction action})
    : this._(isAllowed: true, action: action);

  const ReversalValidationResult.rejected({
    required ReversalAction action,
    required String errorCode,
    required String reason,
  }) : this._(isAllowed: false, action: action, errorCode: errorCode, reason: reason);

  final bool isAllowed;
  final ReversalAction action;
  final String? errorCode;
  final String? reason;

  @override
  List<Object?> get props => <Object?>[isAllowed, action, errorCode, reason];
}
