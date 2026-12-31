abstract class BookingListStrings {
  const BookingListStrings();
  String todaysBookings(String noun);
  String loadFailed(String noun);
  String noneScheduled(String noun);
  String emptyMessage(String noun);
  String get refresh;
  String get allStylists;
  String added(String service, String client);
  String checkedIn(String client, String service);
  String addToTicket(String service, String client);
  String checkIn(String client, String service);
  String serviceWith(String service, String stylist, String code);
  String statusName(String status);
  String replaceTitle(String noun);
  String replaceMessage(String current, String noun);
  String keepCurrent(String client);
  String replaceWith(String client);
}
