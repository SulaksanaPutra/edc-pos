import 'package:pos/core/copy/strings/payment_strings.dart';

final class PaymentStringsId extends PaymentStrings {
  const PaymentStringsId();

  @override
  String get choosePaymentMethod => 'Pilih Metode Pembayaran';

  @override
  String get selectPaymentMethod => 'Pilih Metode Pembayaran';

  @override
  String get edcCardChipOrTap => 'Kartu EDC';

  @override
  String get card => 'Kartu';

  @override
  String get dynamicQris => 'Dynamic QRIS';

  @override
  String orderCaption(String order) => 'ORDER $order';

  @override
  String get totalToPay => 'TOTAL BAYAR';

  @override
  String get edcDisconnected => 'PAX A920 Tidak Terhubung';

  @override
  String get offlineCapReached => 'Mode Offline · Batas Offline Tercapai';

  @override
  String get unavailableOffline => 'Tidak tersedia saat offline';

  @override
  String get unavailableOfflineShort => 'Tidak tersedia saat offline';

  @override
  String get statusPending => 'Menunggu';

  @override
  String get statusAuthorizing => 'Diproses';

  @override
  String get statusHeld => 'Di-hold';

  @override
  String get statusChecking => 'Dicek';

  @override
  String get statusReversing => 'Dibatalkan';

  @override
  String get statusPaid => 'Dibayar';

  @override
  String get statusSettled => 'Settled';

  @override
  String get statusReversed => 'Batal';

  @override
  String get statusDeclined => 'Ditolak';

  @override
  String get statusExpired => 'Kedaluwarsa';

  @override
  String paymentNumber(int number, String method) => 'Pembayaran $number · $method';

  @override
  String get remaining => 'Sisa';

  @override
  String get amountAboveRemaining => 'Jumlah tidak boleh melebihi sisa tagihan.';

  @override
  String get orderTotal => 'Total Order';

  @override
  String get cashRounding => 'Pembulatan Tunai';

  @override
  String get edcTerminalDisconnected => 'Terminal EDC Tidak Terhubung';

  @override
  String get edcTerminalDisconnectedMessage =>
      'Hapus pembayaran kartu EDC atau hubungkan lagi terminalnya untuk lanjut.';

  @override
  String get addedPayments => 'Pembayaran Ditambahkan';

  @override
  String get noPayments => 'Belum ada pembayaran.';

  @override
  String get splitEvenly => 'Bagi Rata';

  @override
  String payAmount(String amount) => 'Bayar $amount';

  @override
  String get splitPayment => 'Split Payment';

  @override
  String unavailableTitle(String title) => '$title · Tidak tersedia';

  @override
  String removeNamed(String title) => 'Hapus $title';

  @override
  String get paymentMethod => 'Metode Pembayaran';

  @override
  String get closeMethodList => 'Tutup daftar metode pembayaran';

  @override
  String get offlineModeCaption => 'Mode Offline: QRIS dan Virtual Account tidak tersedia.';

  @override
  String vaTitle(String bank) => 'Virtual Account $bank';

  @override
  String get copyVa => 'Salin Nomor VA';

  @override
  String get vaCopied => 'Nomor Virtual Account disalin.';

  @override
  String get vaInstructions =>
      'Transfer sesuai jumlah lewat mobile banking atau ATM sebelum waktu habis.';

  @override
  String stillNoResponse(int attempts) => 'Belum ada respons setelah $attempts kali percobaan.';

  @override
  String checkingAttempt(int attempt, int total, int seconds) =>
      'Mengecek… Percobaan $attempt dari $total (coba lagi dalam $seconds dtk)';

  @override
  String get statusUnknown => 'Status Pembayaran Belum Jelas';

  @override
  String get doNotChargeAgain => 'Jangan tagih lagi';

  @override
  String get checkingWentThrough => 'Mengecek apakah pembayaran sudah masuk.';

  @override
  String get orderRef => 'Ref Order';

  @override
  String get method => 'Metode';

  @override
  String get cancelCheckReversal => 'Batalkan & Cek Reversal';

  @override
  String get needsReview => 'Perlu Dicek';

  @override
  String get holdActive => 'Masih Di-hold';

  @override
  String get refunding => 'Refund Diproses';

  @override
  String get refunded => 'Sudah Di-refund';

  @override
  String get splitCancelFailed => 'Tidak bisa dibatalkan otomatis. Minta supervisor untuk cek.';

  @override
  String get splitHoldReleased => 'Hold pembayaran pertama sudah dilepas.';

  @override
  String get splitCancelling => 'Membatalkan pembayaran pertama supaya pelanggan tidak ditagih.';

  @override
  String get releaseFailed => 'Hold tidak bisa dilepas otomatis';

  @override
  String get holdReleased => 'Hold sudah dilepas';

  @override
  String get releasingHold => 'Melepas hold kartu...';

  @override
  String get splitCancelled => 'Split Payment Dibatalkan';

  @override
  String get secondDeclined => 'Pembayaran Kedua Ditolak';

  @override
  String firstPayment(String method) => 'Pembayaran Pertama · $method';

  @override
  String get returnToCart => 'Kembali ke Keranjang';

  @override
  String get releasingPayment => 'Melepas Pembayaran...';

  @override
  String get tryAnotherCard => 'Silakan coba kartu atau metode pembayaran lain.';

  @override
  String get cardNotUsable =>
      'Kartu ini tidak bisa dipakai. Coba kartu atau metode pembayaran lain.';

  @override
  String get cardNotVerified => 'Verifikasi kartu belum selesai. Coba lagi atau pakai kartu lain.';

  @override
  String get cardNotApproved =>
      'Transaksi ini tidak disetujui. Coba kartu atau metode pembayaran lain.';

  @override
  String get cancelledOnTerminal => 'Pembayaran dibatalkan di terminal. Silakan coba lagi.';

  @override
  String get issuerDeclined =>
      'Bank penerbit kartu menolak pembayaran ini. Coba kartu atau metode pembayaran lain.';

  @override
  String get terminalDisconnected => 'Terminal EDC tidak terhubung.';

  @override
  String get terminalProblem => 'Terminal kartu bermasalah. Cek terminalnya lalu coba lagi.';

  @override
  String get cardDeclined => 'Pembayaran Kartu Ditolak';

  @override
  String get edcAttention => 'Terminal EDC Perlu Dicek';

  @override
  String get waitingForCard => 'Menunggu Kartu';

  @override
  String get readingChip => 'Membaca Chip: Jangan Dicabut';

  @override
  String get authorizingIssuer => 'Otorisasi ke Bank Penerbit';

  @override
  String get cardRemovedEarly => 'Kartu Dicabut Terlalu Cepat';

  @override
  String get multipleCards => 'Terdeteksi Lebih dari Satu Kartu';

  @override
  String get offlineQueued => 'Masuk Antrean Approval EDC Offline';

  @override
  String get waitingForCardHint => 'Tap, masukkan, atau gesek kartu di terminal.';

  @override
  String get readingChipHint => 'Tahan kartu. Jangan dicabut.';

  @override
  String get authorizingHint => 'Memproses pembayaran. Mohon tunggu.';

  @override
  String get cardRemovedHint => 'Masukkan atau tap kartu lagi.';

  @override
  String get multipleCardsHint => 'Tap satu kartu saja.';

  @override
  String get offlineQueuedHint => 'Tersimpan offline. Akan sinkron saat online.';

  @override
  String get edcCardPayment => 'Pembayaran Kartu EDC';

  @override
  String get locked => 'Terkunci';

  @override
  String get emvNfc => 'EMV / NFC';

  @override
  String get attemptLimit => 'Batas Percobaan Kartu Tercapai';

  @override
  String get attemptLimitMessage =>
      'Lebih dari 3 percobaan kartu dalam 60 detik. Tunggu sebentar sebelum coba lagi.';

  @override
  String get retryCardRead => 'Baca Kartu Lagi';

  @override
  String get cancelTransaction => 'Batalkan Transaksi';

  @override
  String get cancellingCard => 'Membatalkan Pembayaran';

  @override
  String get cancellingCardHint => 'Mohon tunggu. Jangan tap kartu.';

  @override
  String get cancelUnconfirmed => 'Pembatalan Belum Pasti';

  @override
  String get cancelUnconfirmedHint =>
      'Kartu mungkin masih terpotong. Cek terminal kartu sebelum menerima pembayaran lain.';

  @override
  String get chargedAfterCancel => 'Kartu Sudah Terpotong';

  @override
  String get chargedAfterCancelHint =>
      'Kartu disetujui sebelum pembatalan diterima. Jangan tagih lagi. Minta supervisor untuk refund.';

  @override
  String get codeCancelUnconfirmedHint =>
      'Kode pembayaran belum pasti dibatalkan. Minta pelanggan tidak membayar dengan kode itu. Kode akan dicek lagi sebelum tutup hari.';

  @override
  String get cancelAgain => 'Coba Batalkan Lagi';

  @override
  String get expiredBadge => 'Habis 00:00';

  @override
  String expiresIn(String countdown) => 'Sisa waktu $countdown';

  @override
  String get temporarilyUnavailable => 'Pembayaran Sedang Tidak Tersedia';

  @override
  String get newVa => 'Buat VA Baru';

  @override
  String get newQris => 'Buat QRIS Baru';

  @override
  String get generatingVa => 'Membuat Virtual Account...';

  @override
  String get requestingQris => 'Meminta Dynamic QRIS...';

  @override
  String get checkStatus => 'Cek Status Pembayaran';

  @override
  String get checkingCooldown => 'Mengecek Status (Jeda 5 dtk)';

  @override
  String get cancelPayment => 'Batalkan Pembayaran';

  @override
  String get vaExpired => 'Virtual Account Kedaluwarsa';

  @override
  String get newVaHint => 'Buat nomor Virtual Account baru.';

  @override
  String get newQrHint => 'Buat kode QR baru.';

  @override
  String get requestingQr => 'Meminta Kode QR...';

  @override
  String get awaitingVa => 'Menunggu Nomor Virtual Account';

  @override
  String get awaitingQr => 'Menunggu Kode QR';

  @override
  String qrisCodeFor(String payload) => 'Kode Dynamic QRIS untuk $payload';

  @override
  String get cashPayable => 'Total Tunai';

  @override
  String roundingDelta(String delta) => 'Pembulatan $delta';

  @override
  String get cashTendered => 'Uang Diterima';

  @override
  String get changeDue => 'Kembalian';

  @override
  String get completeCash => 'Selesaikan Pembayaran Tunai';

  @override
  String get executingSplit => 'Memproses Split Payment';

  @override
  String get splitNotCompleted => 'Split Payment Belum Selesai';

  @override
  String get retrySplit => 'Coba Lagi Split Payment';

  @override
  String get paymentNotStarted => 'Pembayaran Belum Dimulai';

  @override
  String get orderNotSaved => 'Sudah Dibayar, Order Belum Tersimpan';

  @override
  String get saveOrderAgain => 'Simpan Lagi';
}
