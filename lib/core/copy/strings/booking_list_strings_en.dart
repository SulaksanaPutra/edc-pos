import 'package:pos/core/copy/strings/booking_list_strings.dart';

final class BookingListStringsEn extends BookingListStrings {
  const BookingListStringsEn();

  @override
  String todaysBookings(String noun) => 'Today’s ${noun}s';

  @override
  String loadFailed(String noun) => 'Could Not Load ${noun}s';

  @override
  String noneScheduled(String noun) => 'No ${noun}s Scheduled';

  @override
  String emptyMessage(String noun) => 'Today’s ${noun.toLowerCase()} list is empty.';

  @override
  String get refresh => 'Refresh';

  @override
  String get allStylists => 'All Stylists';

  @override
  String added(String service, String client) => 'Added $service for $client';

  @override
  String checkedIn(String client, String service) => 'Checked in $client for $service';

  @override
  String addToTicket(String service, String client) => 'Add $service for $client to ticket';

  @override
  String checkIn(String client, String service) => 'Check in $client for $service';

  @override
  String serviceWith(String service, String stylist, String code) =>
      '$service with $stylist ($code)';

  @override
  String replaceTitle(String noun) => 'Replace $noun?';

  @override
  String replaceMessage(String current, String noun) =>
      'This ticket already has the ${noun.toLowerCase()} of $current. A ticket can hold one '
      '${noun.toLowerCase()}. Any coupon is removed when you replace it.';

  @override
  String keepCurrent(String client) => 'Keep $client';

  @override
  String replaceWith(String client) => 'Replace with $client';

  @override
  String statusName(String status) => status;
}
