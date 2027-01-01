import 'package:pos/core/copy/strings/receipt_strings.dart';

final class ReceiptStringsId extends ReceiptStrings {
  const ReceiptStringsId();

  @override
  String get paymentConfirmed => 'Pembayaran Berhasil';

  @override
  String get printReceipt => 'Cetak Struk';

  @override
  String get reprintReceipt => 'Cetak Ulang Struk';

  @override
  String get digitalReceipt => 'Struk Digital';

  @override
  String get startNewOrder => 'Mulai Order Baru';

  @override
  String get startNewSale => 'Mulai Transaksi Baru';

  @override
  String sendVia(String channel) => 'Kirim lewat $channel';

  @override
  String sentTo(String destination, String channel) =>
      'Struk dikirim ke $destination lewat $channel.';

  @override
  String get sending => 'Mengirim...';

  @override
  String get sendReceipt => 'Kirim Struk';

  @override
  String get whatsappNumber => 'Nomor WhatsApp';

  @override
  String get mobileNumber => 'Nomor HP';

  @override
  String get emailAddress => 'Alamat email';

  @override
  String get phoneHint => 'mis. +628123456789';

  @override
  String get emailHint => 'mis. customer@example.com';

  @override
  String printerFault(String fault) => 'Printer bermasalah: $fault';

  @override
  String get paperOk => 'Kertas OK';

  @override
  String get paperOut => 'Kertas Habis';

  @override
  String get lidOpen => 'Tutup Terbuka';

  @override
  String get lowBattery => 'Baterai Lemah';

  @override
  String get bluetoothTimeout => 'Bluetooth Tidak Merespons';

  @override
  String get printerOutOfPaper => 'Kertas Printer Habis';

  @override
  String get printerLidOpen => 'Tutup Printer Terbuka';

  @override
  String get printerLowBattery => 'Baterai Printer Lemah';

  @override
  String get printerTimedOut => 'Koneksi Printer Terputus';

  @override
  String get paymentSaved =>
      'Pembayaran sudah tersimpan. Cetak ulang salinan atau mulai transaksi berikutnya.';

  @override
  String get retryPrint => 'Cetak Ulang (Salinan)';

  @override
  String get switchPrinter => 'Ganti Printer';

  @override
  String get queueForLater => 'Cetak Nanti';

  @override
  String get switchThermalPrinter => 'Ganti Printer Thermal';

  @override
  String get loadingPrinters => 'Memuat printer...';

  @override
  String get printersFailed => 'Printer gagal dimuat';

  @override
  String get noPrinters => 'Belum ada printer';

  @override
  String get reprint => 'Cetak Ulang';

  @override
  String get switchAndReprint => 'Ganti & Cetak Ulang';

  @override
  String get offlineQueue => 'Antrean Pembayaran Offline';

  @override
  String get waitingToSync => 'Menunggu Sinkron';

  @override
  String get totalAmount => 'Jumlah Total';

  @override
  String queuedTab(int count) => 'Antre ($count)';

  @override
  String declinedTab(int count) => 'Ditolak ($count)';

  @override
  String declinedTitle(int count) => '$count Pembayaran Ditolak Perlu Dicek';

  @override
  String get noDeclined => 'Tidak Ada Pembayaran Ditolak';

  @override
  String get declinedMessage => 'Minta supervisor mengecek pembayaran yang ditolak.';

  @override
  String get allSynced => 'Semua pembayaran sudah sinkron.';

  @override
  String queuedMessage(int count) => '$count pembayaran menunggu sinkron. Batas waktunya 4 jam.';

  @override
  String get noQueued => 'Tidak ada pembayaran yang menunggu sinkron.';

  @override
  String get syncNow => 'Sinkronkan';

  @override
  String get printDuplicate => '*** SALINAN / CETAK ULANG ***';

  @override
  String get printReceiptTitle => 'STRUK POS';

  @override
  String get printCheckInTitle => 'CHECK-IN PASS';

  @override
  String printOrder(String id) => 'ORDER: $id';

  @override
  String printRail(String method) => 'METODE: $method';

  @override
  String printTotalAmount(String amount) => 'TOTAL: $amount';

  @override
  String get printStatusPaid => 'STATUS: LUNAS';

  @override
  String get printDeposit => 'Deposit Dibayar';

  @override
  String get printCredit => 'Kredit Booking';

  @override
  String get printTotal => 'TOTAL';

  @override
  String get printRounding => 'Pembulatan';

  @override
  String get printCashReceived => 'Tunai diterima';

  @override
  String get printChange => 'Kembalian';

  @override
  String printPaid(String method) => 'DIBAYAR: $method';

  @override
  String printApproval(String code) => 'KODE APPROVAL: $code';

  @override
  String get printThankYou => 'Terima kasih atas kunjungan Anda!';

  @override
  String printCheckIn(String code) => 'Check-In #$code';

  @override
  String get printGuest => 'Tamu';

  @override
  String get printScheduled => 'Jadwal';

  @override
  String get printNotes => 'Catatan';

  @override
  String get printPaidLine => 'Dibayar';

  @override
  String get printBalanceDue => 'Sisa Bayar';

  @override
  String get printCheckedIn => 'STATUS: SUDAH CHECK-IN';

  @override
  String itemName(String sku, String name) => sku == 'BOOKING-PKG'
      ? 'Paket Booking'
      : sku == 'CUSTOM' && name == 'Custom Amount'
      ? 'Jumlah Manual'
      : name;

  @override
  String printOrderNumber(String id) => 'Order #$id';

  @override
  String get printSubtotal => 'Subtotal';

  @override
  String get printTotalLine => 'Total';

  @override
  String get printDiscount => 'Diskon';
}
