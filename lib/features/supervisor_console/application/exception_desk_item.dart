import 'package:pos/core/copy/strings/supervisor_strings.dart';
import 'package:pos/domain/enums/exception_type.dart';

final class ExceptionDeskItem {
  const ExceptionDeskItem({
    required this.exceptionId,
    required this.exceptionType,
    required this.orderId,
    required this.summary,
    required this.amountMinor,
    required this.targetOrderAlreadyPaid,
  });

  static const String unresolvedPaymentType = 'unresolvedTimeout';

  final String exceptionId;
  final String exceptionType;
  final String orderId;
  final String summary;
  final int amountMinor;
  final bool targetOrderAlreadyPaid;

  bool get isChargedAfterCancel => exceptionType == ExceptionType.chargedAfterCancel.name;

  bool get isUnresolvedPayment => exceptionType == unresolvedPaymentType;

  bool get isPendingReturn => exceptionType == ExceptionType.pendingAutoReversal.name;

  String primaryActionLabel(SupervisorStrings strings) {
    if (exceptionType == 'lateQris') {
      return targetOrderAlreadyPaid ? strings.actionAutoRefund : strings.actionAttach;
    }
    if (isPendingReturn || exceptionType == 'stuckCompensation') {
      return strings.actionRetryReversal;
    }
    if (exceptionType == 'declinedOfflineReplay') {
      return strings.actionVoidRefund;
    }
    if (isChargedAfterCancel) {
      return strings.actionMarkRefunded;
    }
    return strings.actionAcknowledge;
  }
}
