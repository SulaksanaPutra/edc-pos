import 'package:pos/core/copy/strings/register_strings.dart';

final class RegisterStringsId extends RegisterStrings {
  const RegisterStringsId();

  @override
  String heldCount(int count) => 'Hold ($count)';

  @override
  String openHeldOrders(int count) => 'Buka order yang di-hold, $count order';

  @override
  String welcomeTo(String store) => 'Selamat datang di $store';

  @override
  String get needHelp => 'Bantuan';

  @override
  String get selfCheckout => 'Self-Checkout';

  @override
  String get guest => 'Tamu';

  @override
  String heldAt(String time) => 'Di-hold $time';

  @override
  String get keep => 'Tidak Jadi';

  @override
  String get discard => 'Hapus';

  @override
  String get confirmDiscard => 'Ya, Hapus';

  @override
  String get resumeOrder => 'Lanjutkan Order';

  @override
  String get bookingCode => 'Kode Booking';

  @override
  String get arrivalTime => 'Jam Datang';

  @override
  String get depositPaid => 'Deposit Dibayar';

  @override
  String get balanceDue => 'Sisa Bayar';

  @override
  String get bookingCredit => 'Kredit Booking';

  @override
  String creditLeft(String amount) => 'Sisa kredit: $amount';

  @override
  String get addCreditToBill => 'Pakai Kredit di Bill';

  @override
  String creditAdded(String guest) => 'Kredit $guest ditambahkan';

  @override
  String bookingAlreadyHeld(String code) => '$code sudah dipakai di order lain yang disimpan.';

  @override
  String get closeBill => 'Tutup Bill';

  @override
  String removeItemNamed(String name) => 'Hapus Item $name';

  @override
  String get removeItem => 'Hapus Item';

  @override
  String get allItems => 'Semua item';

  @override
  String moreItems(int count) => '+$count lagi';

  @override
  String get helpItemWontScan => 'Item Tidak Bisa Di-scan';

  @override
  String get helpPayment => 'Bantuan Pembayaran';

  @override
  String get helpOther => 'Lainnya';

  @override
  String get assistanceTitle => 'Butuh Bantuan Petugas';

  @override
  String get helpComingTitle => 'Petugas Segera Datang';

  @override
  String get helpComingMessage => 'Petugas sudah diberi tahu. Mohon tunggu di sini.';

  @override
  String get callAgain => 'Panggil Petugas Lagi';

  @override
  String callAgainIn(int seconds) => 'Panggil Lagi dalam $seconds dtk';

  @override
  String get helpPrompt => 'Pilih bantuan yang Anda perlukan.';

  @override
  String get callAttendant => 'Panggil Petugas';

  @override
  String get staffLogin => 'Login Staf';

  @override
  String get returnToBasket => 'Kembali ke Keranjang';

  @override
  String get checkedIn => 'Sudah Check-in';

  @override
  String get proceedToPayment => 'Lanjut ke Pembayaran';

  @override
  String get scanAnother => 'Scan Kode Lain';

  @override
  String get confirmCheckIn => 'Konfirmasi Check-in';

  @override
  String get alreadyCheckedIn => 'Sudah Check-in';

  @override
  String get bookingCancelled => 'Booking Dibatalkan';

  @override
  String get bookingExpired => 'Booking Kedaluwarsa';

  @override
  String get bookingUnavailable => 'Booking Tidak Tersedia';

  @override
  String get alreadyCheckedInMessage => 'Booking ini sudah dipakai untuk check-in.';

  @override
  String get bookingCancelledMessage => 'Booking ini sudah dibatalkan dan tidak bisa dipakai.';

  @override
  String get bookingExpiredMessage => 'Booking ini sudah kedaluwarsa. Silakan hubungi staf.';

  @override
  String get askStaff => 'Silakan hubungi staf.';

  @override
  String itemCount(int count) => '$count item';

  @override
  String get holdOrder => 'Hold Order';

  @override
  String get cartEmptyTitle => 'Keranjang kosong';

  @override
  String get cartEmptyMessage => 'Tambahkan item dulu sebelum hold order.';

  @override
  String get optionalNote => 'Catatan (opsional)';

  @override
  String get holdNoteHint => 'mis. Meja 4 menunggu teman';

  @override
  String get scanProductTitle => 'Scan Barcode Produk';

  @override
  String get skuFallback => 'Ketik SKU di bawah.';

  @override
  String get scannerReady => 'Scanner SKU Siap';

  @override
  String get scannerHint => 'Scan beberapa item sekaligus tanpa menutup scanner.';

  @override
  String addedOne(String name) => '$name · +1 Ditambahkan';

  @override
  String skuLine(String sku) => 'SKU: $sku';

  @override
  String skuNotFound(String sku) => 'SKU tidak ditemukan: $sku';

  @override
  String get skuNotFoundHint => 'Cek barcode atau ketik SKU yang benar.';

  @override
  String get manualSku => 'Ketik SKU';

  @override
  String get skuHint => 'mis. BEV-001';

  @override
  String doneScanningCount(int count) => 'Selesai Scan ($count item)';

  @override
  String openCount(int count) => '$count belum beres';

  @override
  String get calculationDetails => 'Rincian Perhitungan';

  @override
  String get discount => 'Diskon';

  @override
  String get afterDiscount => 'Setelah Diskon';

  @override
  String get rounding => 'Pembulatan';

  @override
  String get serviceFee => 'Biaya Layanan';

  @override
  String get accountDetails => 'Rincian Akun';

  @override
  String addItem(String name) => 'Tambah $name';

  @override
  String addItemIn(String name, String category) => 'Tambah $name, $category';

  @override
  String inCart(int count) => '$count di keranjang';

  @override
  String get bookingPass => 'Booking Pass';

  @override
  String get bookingScanHint => 'Scan dengan HP untuk membuka booking Anda';

  @override
  String get bookingLookupFailed => 'Booking Tidak Ditemukan';

  @override
  String get orEnterBooking => 'Atau ketik kode booking';

  @override
  String get bookingHint => 'mis. BK-7F4K-9M2P';

  @override
  String get refreshQr => 'Refresh QR';

  @override
  String get customKeypadTitle => 'Input Nominal Manual';

  @override
  String get noMatchTitle => 'Item tidak ditemukan';

  @override
  String get noCatalogTitle => 'Katalog masih kosong';

  @override
  String get noMatchMessage => 'Coba nama atau SKU lain, atau hapus pencarian.';

  @override
  String get noCatalogMessage => 'Cek sinkronisasi katalog di Diagnostik Sistem.';

  @override
  String get clearSearch => 'Hapus Pencarian';

  @override
  String get cashierSession => 'Sesi Kasir';

  @override
  String uptime(String role, String uptime) => '$role · aktif $uptime';

  @override
  String shiftSince(String role, String shift, String time) => '$role · Shift $shift (sejak $time)';

  @override
  String get openingFloat => 'Modal Awal';

  @override
  String get exitSelfCheckout => 'Keluar Self-Checkout (Login Staf)';

  @override
  String get lockTerminal => 'Kunci / Ganti Kasir';

  @override
  String get supervisorEod => 'Supervisor & EOD';

  @override
  String get systemDiagnostics => 'Diagnostik Sistem';

  @override
  String get closeSessionMenu => 'Tutup menu sesi';

  @override
  String get boot => 'Boot';

  @override
  String couponWithCode(String label, String code) => '$label ($code)';

  @override
  String removeCoupon(String code) => 'Hapus voucher $code';

  @override
  String minSpend(String amount) => 'Min. $amount';

  @override
  String get applyCouponAction => 'Pakai voucher';

  @override
  String get discount10 => 'Diskon (10%)';

  @override
  String taxTooltip(String tax) => 'Rincian $tax';

  @override
  String taxInfo(String tax) => 'Info rincian $tax';

  @override
  String get customItem => 'Item Manual';

  @override
  String addAmount(String amount) => 'Tambah $amount ke Order';

  @override
  String get addToOrder => 'Tambah ke Order';

  @override
  String get customAmountTitle => 'Nominal Item Manual';

  @override
  String get customNote => 'Catatan item (opsional)';

  @override
  String get customNoteHint => 'mis. Deposit Catering';

  @override
  String get applyCoupon => 'Pakai Voucher';

  @override
  String get couponScanHint => 'Scan dengan HP untuk memakai voucher';

  @override
  String get couponNotApplied => 'Voucher Tidak Bisa Dipakai';

  @override
  String get orEnterCoupon => 'Atau ketik kode voucher';

  @override
  String get couponCode => 'Kode voucher';

  @override
  String get couponHint => 'mis. MEMBER10';

  @override
  String get autoParkedNote => 'Otomatis di-hold saat order lain dibuka';

  @override
  String get closeHeldOrders => 'Tutup Order Hold';

  @override
  String get heldOrders => 'Order Hold';

  @override
  String heldOrdersCount(int count) => 'Order Hold ($count)';

  @override
  String get noHeldTitle => 'Belum ada order di-hold';

  @override
  String get noHeldMessage => 'Pakai Hold Order di kasir untuk menyimpan keranjang.';

  @override
  String itemName(String sku, String name) => sku == 'BOOKING-PKG'
      ? 'Paket Booking'
      : sku == 'CUSTOM' && name == 'Custom Amount'
      ? 'Jumlah Manual'
      : name;

  @override
  String get notProvisioned => 'Terminal ini belum disiapkan untuk self-checkout.';

  @override
  String get unlockStaffSummary => 'Masukkan PIN Supervisor untuk membuka akses staf.';

  @override
  String get elevationTitle => 'Perlu Akses Supervisor';

  @override
  String get elevationSummary => 'Masukkan PIN Supervisor untuk membuka Supervisor Console & EOD.';
}
