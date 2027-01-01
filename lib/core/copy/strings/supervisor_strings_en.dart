import 'package:pos/core/copy/strings/supervisor_strings.dart';

final class SupervisorStringsEn extends SupervisorStrings {
  const SupervisorStringsEn();

  @override
  String get console => 'Supervisor Console';

  @override
  String exceptionsTab(int count) => 'Exceptions ($count)';

  @override
  String get historyTab => 'History & Reversals';

  @override
  String get endOfDayTab => 'End of Day';

  @override
  String get registerTotal => 'Register Total';

  @override
  String get cardTerminalTotal => 'Card Terminal Total';

  @override
  String get bankTotal => 'Bank Total';

  @override
  String get totalsMatch => 'Totals Match';

  @override
  String get totalsMismatch => 'Totals Do Not Match';

  @override
  String get totalsMatchMessage => 'Register, card terminal, and bank totals match.';

  @override
  String get digitalPayments => 'QRIS & Virtual Account';

  @override
  String get notAvailable => 'Not Available';

  @override
  String get enterCountedCash => 'Enter Counted Cash';

  @override
  String get countedCashInvalid => 'Enter the counted amount.';

  @override
  String get saveCount => 'Save Count';

  @override
  String get countCashFirst => 'Count the Cash Drawer';

  @override
  String get countCashFirstMessage => 'Enter the cash you counted before closing the batch.';

  @override
  String get totalsMismatchMessage =>
      'Some totals are different. Check them, or close with supervisor approval.';

  @override
  String get totalsUnavailable => 'Some Totals Could Not Be Checked';

  @override
  String get totalsUnavailableMessage =>
      'The card terminal or bank could not be reached. Try again, or close with supervisor approval.';

  @override
  String get checkTotalsAgain => 'Check Totals Again';

  @override
  String get closingBlocked => 'Batch Cannot Be Closed Yet';

  @override
  String resolveExceptionsFirst(int count) =>
      'Resolve $count open exceptions in the Exceptions tab first.';

  @override
  String resolveHeldOrdersFirst(int count) =>
      'Resume or discard $count held orders on the register first.';

  @override
  String finishPaymentsFirst(int count) =>
      '$count payments have no confirmed result yet. Check them first.';

  @override
  String get checkPayments => 'Check Payments';

  @override
  String get closingFailed => 'Batch Not Closed';

  @override
  String get closingFailedMessage => 'The batch could not be saved. Please try again.';

  @override
  String get approveClosing => 'Approve Difference & Close Batch';

  @override
  String get approveClosingSummary =>
      'Approve closing this batch with totals that do not match or could not be checked.';

  @override
  String closeBatch(int number) => 'Close Batch #$number & End Shift';

  @override
  String get cashDrawer => 'Cash Drawer Verification';

  @override
  String get expectedCash => 'Expected Cash';

  @override
  String get countedCash => 'Counted Cash';

  @override
  String get difference => 'Difference';

  @override
  String get statusAll => 'All';

  @override
  String get statusUnsettled => 'Unsettled';

  @override
  String get statusSettled => 'Settled';

  @override
  String get statusPartiallyRefunded => 'Partially Refunded';

  @override
  String get statusVoided => 'Voided';

  @override
  String get searchHint => 'Search Order ID, ref, or card last 4';

  @override
  String get scanReceiptQr => 'Scan receipt QR code';

  @override
  String get noMatches => 'No matching transactions';

  @override
  String get noMatchesMessage => 'Try a different order number, search term, or status filter.';

  @override
  String get transactionDetails => 'Transaction Details';

  @override
  String get unknownOperator => 'Unknown Operator';

  @override
  String get cashier => 'Cashier';

  @override
  String get time => 'Time';

  @override
  String get method => 'Method';

  @override
  String get card => 'Card';

  @override
  String get reference => 'Reference';

  @override
  String get authCode => 'Auth Code';

  @override
  String get justNow => 'Just now';

  @override
  String get refunded => 'Refunded';

  @override
  String get available => 'Available';

  @override
  String get ledgerBalanced => 'Ledger Balanced';

  @override
  String get ledgerUnbalanced => 'Ledger Out of Balance';

  @override
  String get voidTransaction => 'Void Transaction';

  @override
  String get issueRefund => 'Issue Refund';

  @override
  String get dayTotalsMismatch => 'End-of-Day Mismatch';

  @override
  String get summaryPaymentNotice => 'payment notice';

  @override
  String get summaryAfterExpiry => 'after expiry';

  @override
  String get summaryPendingConfirmation => 'pending confirmation';

  @override
  String get summaryFirstPayment => 'first payment';

  @override
  String get summarySecondPayment => 'second payment';

  @override
  String get lateQris => 'Late QRIS Capture';

  @override
  String get pendingSplitReversal => 'Pending Split Reversal';

  @override
  String get offlineDeclined => 'Offline Capture Declined';

  @override
  String get unresolvedTimeout => 'Unresolved Timeout';

  @override
  String get splitDeclinedSummary =>
      'Second payment declined; refund of first payment pending confirmation';

  @override
  String get doublePaymentGuard => 'Double-Payment Guard Active';

  @override
  String get doublePaymentMessage => 'Order is already paid. Use Auto-Refund with Supervisor PIN.';

  @override
  String get allResolved => 'All Exceptions Resolved';

  @override
  String get allResolvedMessage => 'No open anomalies remain for this shift.';

  @override
  String get actionAutoRefund => 'Auto-Refund';

  @override
  String get actionAttach => 'Attach to Order';

  @override
  String get actionRetryReversal => 'Retry Reversal';

  @override
  String get actionVoidRefund => 'Void & Refund';

  @override
  String get chargedAfterCancel => 'Charged After Cancel';

  @override
  String get actionMarkRefunded => 'Mark as Refunded';

  @override
  String get actionAcknowledge => 'Acknowledge & Reconcile';

  @override
  String get moneyReturnUnconfirmed => 'Money Return Not Confirmed';

  @override
  String get approveVoid => 'Approve Void';

  @override
  String get approveVoidSummary => 'Cancel this sale and return all of the money.';

  @override
  String get approveRefund => 'Approve Refund';

  @override
  String get approveRefundSummary => 'Return money for this sale to the customer.';

  @override
  String get returningMoney => 'Returning Money';

  @override
  String get returningMoneyMessage => 'Waiting for the bank. Keep this screen open.';

  @override
  String get returnOnTerminal => 'Use the Card Terminal';

  @override
  String get terminalReference => 'Reference number on the terminal slip';

  @override
  String get terminalReferenceRequired => 'Enter the reference number from the terminal slip.';

  @override
  String get confirmReturn => 'Confirm';

  @override
  String get saleVoided => 'Sale Voided';

  @override
  String get saleRefunded => 'Refund Complete';

  @override
  String get saleReversedMessage => 'The sale and its records are updated.';

  @override
  String get moneyPartlyReturned => 'Only Part of the Money Was Returned';

  @override
  String get moneyNotReturned => 'Not Completed';

  @override
  String get handBackCash => 'Hand back in cash';

  @override
  String get returnedAsCredit => 'Returned as booking credit';

  @override
  String get bankUnconfirmed =>
      'The bank did not confirm. The money may already be on its way, so try again from the Exceptions tab. The customer will not be paid twice.';

  @override
  String get bankRefused =>
      'The bank refused to return this payment. No money was returned for it.';

  @override
  String get cardNotConfirmed =>
      'The card payment was not confirmed as returned. Try again when you have the terminal slip.';

  @override
  String get reversalNotAllowed =>
      'This amount can no longer be returned. Open the sale again to check it.';

  @override
  String get reversalNotSaved =>
      'The sale could not be updated. Open it again before you return any money.';

  @override
  String voidOnTerminal(String amount, String card) =>
      'Void $amount for $card on the card terminal. Then type the reference number from the slip.';

  @override
  String refundOnTerminal(String amount, String card) =>
      'Refund $amount to $card on the card terminal. Then type the reference number from the slip.';
}
