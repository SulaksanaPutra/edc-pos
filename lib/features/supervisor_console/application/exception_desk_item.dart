/// Immutable view model for an open exception on Screen 05A (`#73`).
class ExceptionDeskItem {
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

  /// Contextual CTA label for the exception type.
  String get primaryActionLabel {
    if (exceptionType == 'lateQris') {
      return targetOrderAlreadyPaid ? 'Auto-Refund' : 'Attach to Order';
    }
    if (exceptionType == 'pendingAutoReversal' || exceptionType == 'stuckCompensation') {
      return 'Retry Reversal';
    }
    if (exceptionType == 'declinedOfflineReplay') {
      return 'Void & Refund';
    }
    return 'Acknowledge & Reconcile';
  }
}
