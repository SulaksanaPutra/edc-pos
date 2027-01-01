import 'package:pos/core/copy/strings/reseller_strings.dart';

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
}
