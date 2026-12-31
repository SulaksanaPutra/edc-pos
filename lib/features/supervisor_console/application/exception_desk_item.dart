import 'package:pos/core/copy/strings/supervisor_strings.dart';

final class ExceptionDeskItem {
  const ExceptionDeskItem({
    required this.exceptionId,
    required this.exceptionType,
    required this.orderId,
    required this.summary,
    required this.amountMinor,
    required this.targetOrderAlreadyPaid,
  });

  final String exceptionId;
  final String exceptionType;
  final String orderId;
  final String summary;
  final int amountMinor;
  final bool targetOrderAlreadyPaid;

  String primaryActionLabel(SupervisorStrings strings) {
    if (exceptionType == 'lateQris') {
      return targetOrderAlreadyPaid ? strings.actionAutoRefund : strings.actionAttach;
    }
    if (exceptionType == 'pendingAutoReversal' || exceptionType == 'stuckCompensation') {
      return strings.actionRetryReversal;
    }
    if (exceptionType == 'declinedOfflineReplay') {
      return strings.actionVoidRefund;
    }
    return strings.actionAcknowledge;
  }
}
