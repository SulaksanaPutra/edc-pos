import 'package:pos/core/copy/strings/payment_strings.dart';

final class PaymentStringsEn extends PaymentStrings {
  const PaymentStringsEn();

  @override
  String get choosePaymentMethod => 'Choose Payment Method';

  @override
  String get selectPaymentMethod => 'Select Payment Method';

  @override
  String get edcCardChipOrTap => 'EDC Card';

  @override
  String get card => 'Card';

  @override
  String get dynamicQris => 'Dynamic QRIS';

  @override
  String orderCaption(String order) => 'ORDER $order';

  @override
  String get totalToPay => 'TOTAL TO PAY';

  @override
  String get edcDisconnected => 'PAX A920 Disconnected';

  @override
  String get offlineCapReached => 'Offline Mode · Offline Cap Reached';

  @override
  String get unavailableOffline => 'Unavailable while offline';

  @override
  String get unavailableOfflineShort => 'Unavailable offline';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusAuthorizing => 'Authorizing';

  @override
  String get statusHeld => 'Held';

  @override
  String get statusChecking => 'Checking';

  @override
  String get statusReversing => 'Reversing';

  @override
  String get statusPaid => 'Paid';

  @override
  String get statusSettled => 'Settled';

  @override
  String get statusReversed => 'Reversed';

  @override
  String get statusDeclined => 'Declined';

  @override
  String get statusExpired => 'Expired';

  @override
  String paymentNumber(int number, String method) => 'Payment $number · $method';

  @override
  String get remaining => 'Remaining';

  @override
  String get amountAboveRemaining => 'Enter no more than the remaining amount.';

  @override
  String get orderTotal => 'Order Total';

  @override
  String get cashRounding => 'Cash Rounding';

  @override
  String get edcTerminalDisconnected => 'EDC Terminal Disconnected';

  @override
  String get edcTerminalDisconnectedMessage =>
      'Remove the EDC card payment or reconnect the terminal to continue.';

  @override
  String get addedPayments => 'Added Payments';

  @override
  String get noPayments => 'No payments added yet.';

  @override
  String get splitEvenly => 'Split Evenly';

  @override
  String payAmount(String amount) => 'Pay $amount';

  @override
  String get splitPayment => 'Split Payment';

  @override
  String unavailableTitle(String title) => '$title · Unavailable';

  @override
  String removeNamed(String title) => 'Remove $title';

  @override
  String get paymentMethod => 'Payment Method';

  @override
  String get closeMethodList => 'Close payment method list';

  @override
  String get offlineModeCaption => 'Offline Mode: QRIS and Virtual Account are unavailable.';

  @override
  String vaTitle(String bank) => '$bank Virtual Account';

  @override
  String get copyVa => 'Copy VA Number';

  @override
  String get vaCopied => 'Virtual Account number copied.';

  @override
  String get vaInstructions =>
      'Transfer the exact amount via mobile banking or ATM before the timer expires.';

  @override
  String stillNoResponse(int attempts) => 'Still no response after $attempts attempts.';

  @override
  String checkingAttempt(int attempt, int total, int seconds) =>
      'Checking… Attempt $attempt of $total (retry in ${seconds}s)';

  @override
  String get statusUnknown => 'Payment Status Unknown';

  @override
  String get doNotChargeAgain => 'Do not charge again';

  @override
  String get checkingWentThrough => 'Checking if the payment went through.';

  @override
  String get orderRef => 'Order Ref';

  @override
  String get method => 'Method';

  @override
  String get cancelCheckReversal => 'Cancel & Check Reversal';

  @override
  String get needsReview => 'Needs Review';

  @override
  String get holdActive => 'Hold Active';

  @override
  String get refunding => 'Refunding';

  @override
  String get refunded => 'Refunded';

  @override
  String get splitCancelFailed =>
      'Could not cancel automatically. Please ask a supervisor to review.';

  @override
  String get splitHoldReleased => 'The first payment hold has been released.';

  @override
  String get splitCancelling => 'Cancelling the first payment so the customer is not charged.';

  @override
  String get releaseFailed => 'Unable to release hold automatically';

  @override
  String get holdReleased => 'Hold released';

  @override
  String get releasingHold => 'Releasing card hold...';

  @override
  String get splitCancelled => 'Split Payment Cancelled';

  @override
  String get secondDeclined => 'Second Payment Declined';

  @override
  String firstPayment(String method) => 'First Payment · $method';

  @override
  String get returnToCart => 'Return to Cart';

  @override
  String get releasingPayment => 'Releasing Payment...';

  @override
  String get tryAnotherCard => 'Please try another card or payment method.';

  @override
  String get cardNotUsable =>
      'This card could not be used. Please try another card or payment method.';

  @override
  String get cardNotVerified =>
      'Card verification was not completed. Please try again or use another card.';

  @override
  String get cardNotApproved =>
      'This transaction could not be approved. Please try another card or payment method.';

  @override
  String get cancelledOnTerminal => 'The payment was cancelled on the terminal. You can try again.';

  @override
  String get issuerDeclined =>
      'The card issuer did not approve this payment. Please try another card or payment method.';

  @override
  String get terminalDisconnected => 'EDC terminal is disconnected.';

  @override
  String get terminalProblem =>
      'The card terminal reported a problem. Check the terminal and try again.';

  @override
  String get cardDeclined => 'Card Payment Declined';

  @override
  String get edcAttention => 'EDC Terminal Attention Required';

  @override
  String get waitingForCard => 'Waiting for Card';

  @override
  String get readingChip => 'Reading Chip: Do Not Remove';

  @override
  String get authorizingIssuer => 'Authorizing with Card Issuer';

  @override
  String get cardRemovedEarly => 'Card Removed Too Early';

  @override
  String get multipleCards => 'Multiple Cards Detected';

  @override
  String get offlineQueued => 'Queued for Offline EDC Approval';

  @override
  String get waitingForCardHint => 'Tap, insert, or swipe card on the terminal.';

  @override
  String get readingChipHint => 'Keep the card steady. Do not remove.';

  @override
  String get authorizingHint => 'Processing payment. Please wait.';

  @override
  String get cardRemovedHint => 'Re-insert or tap the card to try again.';

  @override
  String get multipleCardsHint => 'Tap only one card at a time.';

  @override
  String get offlineQueuedHint => 'Saved offline. Will sync when connected.';

  @override
  String get edcCardPayment => 'EDC Card Payment';

  @override
  String get locked => 'Locked';

  @override
  String get emvNfc => 'EMV / NFC';

  @override
  String get attemptLimit => 'Card Attempt Limit Reached';

  @override
  String get attemptLimitMessage =>
      'More than 3 card attempts within 60 seconds. Wait before retrying.';

  @override
  String get retryCardRead => 'Retry Card Read';

  @override
  String get cancelTransaction => 'Cancel Transaction';

  @override
  String get cancellingCard => 'Cancelling Payment';

  @override
  String get cancellingCardHint => 'Please wait. Do not tap a card.';

  @override
  String get cancelUnconfirmed => 'Cancel Not Confirmed';

  @override
  String get cancelUnconfirmedHint =>
      'The card may still be charged. Check the card terminal before taking another payment.';

  @override
  String get chargedAfterCancel => 'Card Was Charged';

  @override
  String get chargedAfterCancelHint =>
      'The card was approved before the cancel arrived. Do not charge again. Ask a supervisor to refund it.';

  @override
  String get codeCancelUnconfirmedHint =>
      'We could not confirm that the payment code was cancelled. Ask the customer not to pay with it. It will be checked again before the day is closed.';

  @override
  String get cancelAgain => 'Try Cancel Again';

  @override
  String get expiredBadge => 'Expired 00:00';

  @override
  String expiresIn(String countdown) => 'Expires $countdown';

  @override
  String get temporarilyUnavailable => 'Payment Temporarily Unavailable';

  @override
  String get newVa => 'Generate New VA';

  @override
  String get newQris => 'Generate New QRIS';

  @override
  String get generatingVa => 'Generating Virtual Account...';

  @override
  String get requestingQris => 'Requesting Dynamic QRIS...';

  @override
  String get checkStatus => 'Check Payment Status';

  @override
  String get checkingCooldown => 'Checking Status (5s Cooldown)';

  @override
  String get cancelPayment => 'Cancel Payment';

  @override
  String get vaExpired => 'Virtual Account Expired';

  @override
  String get newVaHint => 'Generate a new Virtual Account number.';

  @override
  String get newQrHint => 'Generate a new QR code.';

  @override
  String get requestingQr => 'Requesting QR Code...';

  @override
  String get awaitingVa => 'Awaiting Virtual Account Number';

  @override
  String get awaitingQr => 'Awaiting QR Code';

  @override
  String qrisCodeFor(String payload) => 'Dynamic QRIS code for $payload';

  @override
  String get cashPayable => 'Cash Payable';

  @override
  String roundingDelta(String delta) => 'Rounding $delta';

  @override
  String get cashTendered => 'Cash Tendered';

  @override
  String get changeDue => 'Change Due';

  @override
  String get completeCash => 'Complete Cash Payment';

  @override
  String get executingSplit => 'Executing Split Payment';

  @override
  String get splitNotCompleted => 'Split Payment Not Completed';

  @override
  String get retrySplit => 'Retry Split Payment';

  @override
  String get paymentNotStarted => 'Payment Not Started';

  @override
  String get orderNotSaved => 'Payment Received, Order Not Saved';

  @override
  String get saveOrderAgain => 'Save Again';
}
