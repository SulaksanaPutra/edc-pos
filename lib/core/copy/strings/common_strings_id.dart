import 'package:pos/core/copy/strings/common_strings.dart';

final class CommonStringsId extends CommonStrings {
  const CommonStringsId();

  @override
  String get cancel => 'Batal';

  @override
  String get back => 'Kembali';

  @override
  String get close => 'Tutup';

  @override
  String get done => 'Selesai';

  @override
  String get add => 'Tambah';

  @override
  String get apply => 'Pakai';

  @override
  String get find => 'Cari';

  @override
  String get clear => 'Hapus';

  @override
  String get total => 'Total';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get amount => 'Jumlah';

  @override
  String get retry => 'Coba lagi';

  @override
  String get tryAgain => 'Coba Lagi';

  @override
  String get cash => 'Tunai';

  @override
  String get qris => 'QRIS';

  @override
  String get virtualAccount => 'Virtual Account';

  @override
  String get edcCard => 'Kartu EDC';

  @override
  String get splitTender => 'Split Payment';

  @override
  String get nothingDue => 'Tidak Ada Tagihan';

  @override
  String get scanWord => 'Scan';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String get status => 'Status';

  @override
  String get systemReady => 'Sistem Siap';

  @override
  String get printer => 'Printer';

  @override
  String cashierLine(String register, String cashier) => '$register · Kasir: $cashier';

  @override
  String resellerLine(String register, String reseller) => '$register · Reseller: $reseller';

  @override
  String terminalCashierLine(String terminal, String cashier) =>
      'Terminal $terminal · Kasir: $cashier';

  @override
  String get systemFault => 'Sistem bermasalah';

  @override
  String get systemAlert => 'Perlu dicek';

  @override
  String exceptions(int count) => '$count Exception';

  @override
  String offlineQueued(int count) => 'Offline · $count Antre';

  @override
  String get backLocked => 'Tidak bisa kembali selama pembayaran';

  @override
  String stepOf(int step, int total) => 'Langkah $step dari $total';

  @override
  String batchLabel(int number, {required bool isOpen}) =>
      'Batch #$number · ${isOpen ? 'Open' : 'Settled'}';

  @override
  String get register => 'Kasir';

  @override
  String get backToRegister => 'Kembali ke Kasir';

  @override
  String navigationTabs(String title) => 'Tab navigasi $title';

  @override
  String openStatusMenu(String label) => '$label, buka menu status';

  @override
  String openStatusMenuCount(String label, int count) =>
      '$label, $count item status, buka menu status';

  @override
  String get clearPasscode => 'Hapus PIN';

  @override
  String get tripleZero => 'Tiga nol';

  @override
  String get doubleZero => 'Dua nol';

  @override
  String get storeNotReadyTitle => 'Pengaturan Toko Belum Dimuat';

  @override
  String get storeNotReadyMessage =>
      'Mata uang dan pajak belum tersedia, jadi penjualan dihentikan sementara. Periksa koneksi internet, lalu coba lagi.';

  @override
  String get plus => 'Tambah';

  @override
  String get backspace => 'Hapus satu angka';

  @override
  String get selectAnOption => 'Pilih salah satu';

  @override
  String get closeOptions => 'Tutup pilihan';

  @override
  String get passcode => 'PIN';

  @override
  String digitsEntered(String label, int count, int total) =>
      '$label: $count dari $total angka diisi';

  @override
  String get searchItemsHint => 'Cari item atau SKU';

  @override
  String get scanCode => 'Scan barcode atau QR';

  @override
  String get clearSearch => 'Hapus pencarian';

  @override
  String get qrExpired => 'QR Kedaluwarsa';

  @override
  String get scannableQr => 'QR siap di-scan';

  @override
  String decreaseQuantity(String item) => 'Kurangi jumlah $item';

  @override
  String increaseQuantity(String item) => 'Tambah jumlah $item';

  @override
  String quantityOf(String item, int count) => 'Jumlah $item: $count';

  @override
  String hoursMinutes(int hours, String minutes) => '${hours}j ${minutes}m';

  @override
  String minutesSeconds(int minutes, String seconds) => '${minutes}m ${seconds}d';

  @override
  String secondsShort(int seconds) => '${seconds}d';

  @override
  String order(String id) => 'Order $id';

  @override
  String orderNumber(String id) => 'Order #$id';

  @override
  String get terminalLabel => 'Terminal';

  @override
  String get language => 'Bahasa';

  @override
  String get changeLanguage => 'Ganti bahasa';

  @override
  String get languageNotSaved => 'Bahasa sudah diganti, tapi belum tersimpan di terminal ini.';

  @override
  String get ledgerEmpty => 'Belum ada catatan ledger.';

  @override
  String get ledgerBalanced => 'Balance';

  @override
  String get ledgerUnbalanced => 'Ledger Tidak Balance';

  @override
  String get ledgerNetDelta => 'Selisih';

  @override
  String get ledgerSeq => 'No.';

  @override
  String get ledgerAccount => 'Akun (DR -> CR)';

  @override
  String get ledgerAmount => 'Jumlah';

  @override
  String get ledgerHash => 'Hash';

  @override
  String get routeList => 'Pilihan Halaman';

  @override
  String get routeBoot => 'Mulai';

  @override
  String get routeRegister => 'Register';

  @override
  String get routePayment => 'Pembayaran';

  @override
  String get routeReceipt => 'Struk';

  @override
  String get routeSupervisor => 'Supervisor';

  @override
  String get routeLocked => 'Pembayaran sedang berjalan';

  @override
  String get routeUnavailable => 'Halaman Tidak Tersedia';

  @override
  String get routeUnavailableMessage => 'Halaman ini tidak bisa dibuka. Kembali lalu coba lagi.';

  @override
  String get appNotSetUpTitle => 'Aplikasi Belum Disiapkan';

  @override
  String get appNotSetUpMessage =>
      'Aplikasi ini belum terhubung ke toko, jadi belum bisa dipakai. '
      'Hubungi tim support untuk memasang versi yang benar.';
}
