import 'package:pos/core/copy/strings/notice_strings.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/notice.dart';

final class NoticeStringsEn extends NoticeStrings {
  const NoticeStringsEn();

  @override
  String text(Notice notice) => switch (notice.code) {
    NoticeCode.genericFailure => 'Something went wrong. Please try again.',
    NoticeCode.couponCodeRequired => 'Enter a coupon code to apply.',
    NoticeCode.couponUnavailable => 'Coupon validation is not available right now.',
    NoticeCode.couponValidateFailed => 'Could not validate coupon. Please try again.',
    NoticeCode.couponNotFound => 'Coupon code not found. Please check and try again.',
    NoticeCode.couponMinSpend => 'Minimum order ${amountText(notice)} required for ${notice.name}.',
    NoticeCode.couponNotApplicable => 'This coupon cannot be applied to your order.',
    NoticeCode.couponUnreachable => 'Unable to verify coupon right now. Please try again.',
    NoticeCode.couponInvalidResponse => 'Invalid coupon response. Please try again.',
    NoticeCode.bookingCodeRequired => 'Enter a booking code or scan the QR with your phone.',
    NoticeCode.bookingLoadFailed => 'Could not load booking details. Please try again.',
    NoticeCode.bookingNotFound => 'Booking "${notice.name}" was not found.',
    NoticeCode.bookingInvalidCode => 'Invalid booking code. Please check and try again.',
    NoticeCode.bookingUnreachable => 'Unable to verify booking right now. Please try again.',
    NoticeCode.bookingUnreadable => 'Booking details could not be read. Please try again.',
    NoticeCode.checkInFailed => 'Could not confirm check-in. Please try again.',
    NoticeCode.checkInAlreadyDone => 'This booking has already been checked in.',
    NoticeCode.checkInUnreachable => 'Unable to confirm check-in right now. Please try again.',
    NoticeCode.checkInUnreadable => 'Check-in response could not be read. Please try again.',
    NoticeCode.receiptDestinationRequired => switch (notice.name) {
      'EMAIL' => 'Enter an email address to send the receipt.',
      'SMS' => 'Enter a mobile number to send the receipt.',
      _ => 'Enter a WhatsApp number to send the receipt.',
    },
    NoticeCode.receiptEmailInvalid => 'Enter a valid email address.',
    NoticeCode.receiptPhoneInvalid => 'Enter a valid phone number.',
    NoticeCode.receiptRecipientInvalid => 'Please check the recipient details and try again.',
    NoticeCode.receiptSendFailed => 'Unable to send receipt right now. Please try again.',
    NoticeCode.receiptResponseInvalid => 'Invalid server response. Please try again.',
    NoticeCode.vaUnavailable => 'Unable to generate a Virtual Account right now. Please try again.',
    NoticeCode.qrUnavailable => 'Unable to generate a QR code right now. Please try again.',
    NoticeCode.paymentNotCompleted => 'This payment did not go through. Please try again.',
    NoticeCode.paymentExpired => 'This payment has expired. Please start a new one.',
    NoticeCode.paymentStatusUnavailable =>
      'Unable to check the payment status right now. Please try again.',
    NoticeCode.splitNotReady =>
      'This split payment could not be started. Go back to the register and try again.',
    NoticeCode.splitPaymentFailed => 'Payment ${notice.count} did not go through.',
    NoticeCode.splitTotalMismatch =>
      'The payments do not match the order total. Ask a supervisor to review.',
    NoticeCode.paymentSaveFailed =>
      'The order could not be saved, so the customer was not charged. Please try again.',
    NoticeCode.splitSaveFailed =>
      'The customer has already been charged, but the order is not saved yet. '
          'Do not charge them again. Try saving again.',
    NoticeCode.splitPaymentUnconfirmed =>
      'Payment ${notice.count} may have been charged. '
          'Check with the customer or a supervisor before charging again.',
    NoticeCode.shiftAlreadyOpen => 'An active shift is already open on this terminal.',
    NoticeCode.bootDataFailed => 'Unable to load terminal boot data. Please retry.',
    NoticeCode.clockResyncFailed => 'Unable to resync server clock. Please retry.',
    NoticeCode.badgeUnknown => 'Staff badge not recognized for this terminal.',
    NoticeCode.floatNegative => 'Opening cash float cannot be negative.',
    NoticeCode.pinTryLater => 'Too many wrong passcodes. Try again in ${notice.count} seconds.',
    NoticeCode.pinLockedOut => 'Too many wrong passcodes. Ask your supervisor for help.',
    NoticeCode.pinAttemptFailed => 'Invalid passcode. Attempt ${notice.count} failed.',
    NoticeCode.storeSettingsMissing =>
      'Store settings are not loaded yet. Check the connection and try again.',
    NoticeCode.shiftOpenFailed => 'Unable to open shift right now. Please retry.',
    NoticeCode.lockSaveFailed => 'Unable to lock this terminal. Please retry.',
    NoticeCode.unlockPinRequired => 'Enter a 6-digit passcode to unlock.',
    NoticeCode.pinIncorrect =>
      'Incorrect PIN (${notice.name}). ${notice.count} ${notice.count == 1 ? 'attempt' : 'attempts'} before 30s cooldown.',
    NoticeCode.ownerPinInvalid =>
      'Invalid passcode for active shift owner. Try again or use Supervisor Takeover.',
    NoticeCode.shiftResumeFailed => 'Unable to resume shift right now. Please retry.',
    NoticeCode.takeoverRoleRequired => 'Supervisor role required for shift takeover.',
    NoticeCode.supervisorPinInvalid => 'Invalid supervisor PIN.',
    NoticeCode.takeoverFailed => 'Unable to complete supervisor takeover. Please retry.',
    NoticeCode.refundOutOfRange =>
      'Refund amount must be greater than zero and at most ${amountText(notice)}.',
    NoticeCode.reasonRequired => 'Select a reason code to continue.',
    NoticeCode.refundInvalid =>
      'Refund amount must be greater than 0 and within the refundable limit.',
    NoticeCode.cardActivityCheckRequired => 'Confirm the card activity check before authorizing.',
    NoticeCode.supervisorPinRequired => 'Enter a 6-digit supervisor PIN.',
    NoticeCode.elevationRoleRequired =>
      'Supervisor role required. Staff credentials cannot authorize this action.',
    NoticeCode.overrideNotSetUp => 'Supervisor QR unlock is not set up on this terminal.',
    NoticeCode.overrideUnreadable => 'This is not a valid supervisor override QR.',
    NoticeCode.overrideOtherTerminal => 'This override QR is for a different terminal.',
    NoticeCode.overrideAlreadyUsed => 'This override QR was already used.',
    NoticeCode.overrideRejected => 'Supervisor override QR rejected.',
    NoticeCode.recoveryScanning => 'Checking for unfinished payments.',
    NoticeCode.recoveryNone => 'No unfinished payments found.',
    NoticeCode.recoveryDetected => 'Unfinished payment found. Check its status before continuing.',
    NoticeCode.recoveryInquiring => 'Checking the payment status.',
    NoticeCode.recoveryStillPending =>
      'The payment is still being processed. Check again, or wait for the supervisor bypass.',
    NoticeCode.recoveryStale => 'The payment status has not been updated yet. Please check again.',
    NoticeCode.recoveryResolvedPaid => 'The payment was confirmed as paid.',
    NoticeCode.recoveryResolvedUnpaid => 'The payment was confirmed as not charged.',
    NoticeCode.recoveryRemaining => 'Payment status confirmed. ${notice.count} remaining.',
    NoticeCode.recoveryUnreachable =>
      'Could not check the payment status. Retry, or use Supervisor Exception Bypass after 15s.',
    NoticeCode.recoveryDeferred => 'Moved to the exception list by ${notice.name}.',
    NoticeCode.bookingListUnavailable =>
      'Unable to load today’s appointments right now. Please try again.',
    NoticeCode.bookingListUnreadable => 'Today’s appointments could not be read. Please try again.',
    NoticeCode.resellerBookingNotCreated =>
      'The customer has paid, but the booking is not ready yet. Do not charge again. We will keep trying.',
    NoticeCode.resellerBookingNotSaved =>
      'The booking is not created yet. Check the connection and try again.',
    NoticeCode.resellerSalesUnavailable => 'Connect to the internet to see your latest sales.',
    NoticeCode.resellerSignInExpired => 'Your sign-in has ended. Sign out, then sign in again.',
    NoticeCode.resellerSignInRefused => 'The reseller code or PIN is not correct.',
    NoticeCode.resellerSignInUnavailable =>
      'Unable to sign in right now. Check the connection and try again.',
  };
}
