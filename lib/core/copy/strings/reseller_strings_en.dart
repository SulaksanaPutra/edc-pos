import 'package:pos/core/copy/strings/reseller_strings.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';

final class ResellerStringsEn extends ResellerStrings {
  const ResellerStringsEn();

  @override
  String get signInTitle => 'Reseller Sign-In';

  @override
  String get codeLabel => 'Reseller code';

  @override
  String get codeHint => 'e.g., RS-123';

  @override
  String get pinLabel => '6-digit PIN';

  @override
  String get signIn => 'Sign In';

  @override
  String get sessionTitle => 'Reseller Session';

  @override
  String get signOut => 'Sign Out';

  @override
  String get bookingTitle => 'Booking Details';

  @override
  String get customerName => 'Customer name';

  @override
  String get date => 'Date';

  @override
  String get time => 'Time';

  @override
  String get selectDate => 'Choose a date';

  @override
  String get selectTime => 'Choose a time';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get optionalNote => 'Note (optional)';

  @override
  String get noteHint => 'e.g., Pick up at the hotel';

  @override
  String get timePast => 'This time has already passed. Choose a later time.';

  @override
  String get continueToPayment => 'Continue to Payment';

  @override
  String get bookingCode => 'Booking Code';

  @override
  String get creatingBooking => 'Creating the booking…';

  @override
  String get mySales => 'My Sales';

  @override
  String get todaySales => "Today's sales";

  @override
  String get todayCommission => "Today's commission";

  @override
  String get recentSales => 'Recent Sales';

  @override
  String get commission => 'Commission';

  @override
  String get commissionReversed => 'Commission taken back';

  @override
  String get refunded => 'Refunded';

  @override
  String get partlyRefunded => 'Partly refunded';

  @override
  String get noSales => 'No sales yet';

  @override
  String get noSalesHint => 'Bookings you sell will show here.';

  @override
  String get salesUnavailable => 'Cannot show your sales';

  @override
  String get loadingSales => 'Loading your sales';

  @override
  String get refreshSales => 'Refresh';

  @override
  String get payment => 'Payment';

  @override
  String get payNow => 'Pay now';

  @override
  String get payAtCheckIn => 'Pay at check-in';

  @override
  String get couponNeedsFullPayment => 'Orders with a coupon are paid in full now.';

  @override
  String get createBooking => 'Create Booking';

  @override
  String get bookingCreated => 'Booking Created';

  @override
  String get partlyPaid => 'Partly paid';

  @override
  String get fullyPaid => 'Paid';

  @override
  String get notPaidYet => 'Not paid yet';

  @override
  String get paidSoFar => 'Paid so far';

  @override
  String get commissionPending => 'Commission after check-in';

  @override
  String get partAmountMissing => 'Enter an amount.';

  @override
  String partAmountTooHigh(String total) => 'Enter less than $total.';

  @override
  String paymentPlan(ResellerPaymentPlan plan) => switch (plan) {
    ResellerPaymentPlan.full => 'Pay in Full',
    ResellerPaymentPlan.partial => 'Pay Part',
    ResellerPaymentPlan.atCheckIn => 'At Check-In',
  };
}
