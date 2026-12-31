import 'package:pos/core/copy/strings/booking_list_strings.dart';

final class BookingListStringsId extends BookingListStrings {
  const BookingListStringsId();

  @override
  String todaysBookings(String noun) => '$noun Hari Ini';

  @override
  String loadFailed(String noun) => '$noun Gagal Dimuat';

  @override
  String noneScheduled(String noun) => 'Belum Ada $noun';

  @override
  String emptyMessage(String noun) => 'Tidak ada ${noun.toLowerCase()} untuk hari ini.';

  @override
  String get refresh => 'Refresh';

  @override
  String get allStylists => 'Semua Stylist';

  @override
  String added(String service, String client) => '$service untuk $client ditambahkan';

  @override
  String checkedIn(String client, String service) => '$client sudah check-in untuk $service';

  @override
  String addToTicket(String service, String client) => 'Tambahkan $service untuk $client ke tiket';

  @override
  String checkIn(String client, String service) => 'Check-in $client untuk $service';

  @override
  String serviceWith(String service, String stylist, String code) =>
      '$service dengan $stylist ($code)';

  @override
  String replaceTitle(String noun) => 'Ganti $noun?';

  @override
  String replaceMessage(String current, String noun) =>
      'Tiket ini sudah berisi ${noun.toLowerCase()} atas nama $current. Satu tiket hanya untuk '
      'satu ${noun.toLowerCase()}. Coupon akan dihapus kalau diganti.';

  @override
  String keepCurrent(String client) => 'Tetap $client';

  @override
  String replaceWith(String client) => 'Ganti ke $client';

  @override
  String statusName(String status) => switch (status.trim().toLowerCase()) {
    'arrived' => 'Sudah Datang',
    'confirmed' => 'Terkonfirmasi',
    'checked in' => 'Sudah Check-in',
    'completed' => 'Selesai',
    'cancelled' => 'Dibatalkan',
    _ => status,
  };
}
