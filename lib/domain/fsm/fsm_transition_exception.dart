import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';

class FsmTransitionException implements Exception {
  const FsmTransitionException({
    required this.message,
    required this.current,
    required this.target,
    required this.currentSeq,
    required this.incomingSeq,
    this.batchStatus,
  });

  final String message;
  final PaymentLegState current;
  final PaymentLegState target;
  final int currentSeq;
  final int incomingSeq;
  final BatchStatus? batchStatus;

  @override
  String toString() {
    final batchLabel = batchStatus?.wireValue ?? 'NONE';
    return 'FsmTransitionException: $message '
        '(${current.wireValue}[seq:$currentSeq] -> '
        '${target.wireValue}[seq:$incomingSeq], batch:$batchLabel)';
  }
}
