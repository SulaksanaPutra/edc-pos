import 'package:pos/core/copy/strings/supervisor_strings.dart';

final class SupervisorStringsId extends SupervisorStrings {
  const SupervisorStringsId();

  @override
  String get console => 'Konsol Supervisor';

  @override
  String exceptionsTab(int count) => 'Exception ($count)';

  @override
  String get historyTab => 'Riwayat & Reversal';

  @override
  String get endOfDayTab => 'End of Day';

  @override
  String get registerTotal => 'Total Kasir';

  @override
  String get cardTerminalTotal => 'Total Terminal Kartu';

  @override
  String get bankTotal => 'Total Bank';

  @override
  String get totalsMatch => 'Total Cocok';

  @override
  String get totalsMismatch => 'Total Tidak Cocok';

  @override
  String get totalsMatchMessage => 'Total kasir, terminal kartu, dan bank sudah cocok.';

  @override
  String get digitalPayments => 'QRIS & Virtual Account';

  @override
  String get notAvailable => 'Tidak Tersedia';

  @override
  String get enterCountedCash => 'Isi Kas Dihitung';

  @override
  String get countedCashInvalid => 'Isi jumlah yang dihitung.';

  @override
  String get saveCount => 'Simpan Hitungan';

  @override
  String get countCashFirst => 'Hitung Laci Kas';

  @override
  String get countCashFirstMessage => 'Isi kas yang dihitung sebelum menutup batch.';

  @override
  String get totalsMismatchMessage =>
      'Ada total yang berbeda. Cek dulu, atau tutup dengan persetujuan supervisor.';

  @override
  String get totalsUnavailable => 'Sebagian Total Belum Bisa Dicek';

  @override
  String get totalsUnavailableMessage =>
      'Terminal kartu atau bank tidak terhubung. Coba lagi, atau tutup dengan persetujuan supervisor.';

  @override
  String get checkTotalsAgain => 'Cek Total Lagi';

  @override
  String get closingBlocked => 'Batch Belum Bisa Ditutup';

  @override
  String resolveExceptionsFirst(int count) => 'Selesaikan dulu $count exception di tab Exception.';

  @override
  String resolveHeldOrdersFirst(int count) =>
      'Lanjutkan atau hapus dulu $count order yang ditahan di kasir.';

  @override
  String finishPaymentsFirst(int count) => '$count pembayaran belum jelas hasilnya. Cek dulu.';

  @override
  String get checkPayments => 'Cek Pembayaran';

  @override
  String get closingFailed => 'Batch Belum Ditutup';

  @override
  String get closingFailedMessage => 'Batch gagal disimpan. Coba lagi.';

  @override
  String get approveClosing => 'Setujui Selisih & Tutup Batch';

  @override
  String get approveClosingSummary =>
      'Setujui penutupan batch dengan total yang tidak cocok atau belum bisa dicek.';

  @override
  String closeBatch(int number) => 'Tutup Batch #$number & Akhiri Shift';

  @override
  String get cashDrawer => 'Cek Laci Kas';

  @override
  String get expectedCash => 'Kas Seharusnya';

  @override
  String get countedCash => 'Kas Dihitung';

  @override
  String get difference => 'Selisih';

  @override
  String get statusAll => 'Semua';

  @override
  String get statusUnsettled => 'Belum Settled';

  @override
  String get statusSettled => 'Settled';

  @override
  String get statusPartiallyRefunded => 'Refund Sebagian';

  @override
  String get statusVoided => 'Di-void';

  @override
  String get searchHint => 'Cari Order ID, ref, atau 4 angka terakhir kartu';

  @override
  String get scanReceiptQr => 'Scan QR struk';

  @override
  String get noMatches => 'Transaksi tidak ditemukan';

  @override
  String get noMatchesMessage => 'Coba nomor order, kata pencarian, atau filter status lain.';

  @override
  String get transactionDetails => 'Detail Transaksi';

  @override
  String get unknownOperator => 'Operator Tidak Dikenal';

  @override
  String get cashier => 'Kasir';

  @override
  String get time => 'Waktu';

  @override
  String get method => 'Metode';

  @override
  String get card => 'Kartu';

  @override
  String get reference => 'Referensi';

  @override
  String get authCode => 'Kode Auth';

  @override
  String get justNow => 'Baru saja';

  @override
  String get refunded => 'Sudah Di-refund';

  @override
  String get available => 'Tersisa';

  @override
  String get ledgerBalanced => 'Ledger Sudah Balance';

  @override
  String get ledgerUnbalanced => 'Ledger Tidak Balance';

  @override
  String get voidTransaction => 'Void Transaksi';

  @override
  String get issueRefund => 'Proses Refund';

  @override
  String get dayTotalsMismatch => 'Selisih Tutup Hari';

  @override
  String get summaryPaymentNotice => 'notifikasi pembayaran';

  @override
  String get summaryAfterExpiry => 'setelah kedaluwarsa';

  @override
  String get summaryPendingConfirmation => 'menunggu konfirmasi';

  @override
  String get summaryFirstPayment => 'pembayaran pertama';

  @override
  String get summarySecondPayment => 'pembayaran kedua';

  @override
  String get lateQris => 'QRIS Terlambat Masuk';

  @override
  String get pendingSplitReversal => 'Reversal Split Payment Tertunda';

  @override
  String get offlineDeclined => 'Transaksi Offline Ditolak';

  @override
  String get unresolvedTimeout => 'Timeout Belum Selesai';

  @override
  String get splitDeclinedSummary =>
      'Pembayaran kedua ditolak; refund pembayaran pertama menunggu konfirmasi';

  @override
  String get doublePaymentGuard => 'Pengaman Bayar Dobel Aktif';

  @override
  String get doublePaymentMessage =>
      'Order sudah dibayar. Pakai Auto-Refund dengan PIN supervisor.';

  @override
  String get allResolved => 'Semua Exception Sudah Beres';

  @override
  String get allResolvedMessage => 'Tidak ada masalah yang tersisa di shift ini.';

  @override
  String get actionAutoRefund => 'Auto-Refund';

  @override
  String get actionAttach => 'Kaitkan ke Order';

  @override
  String get actionRetryReversal => 'Coba Lagi Reversal';

  @override
  String get actionVoidRefund => 'Void & Refund';

  @override
  String get chargedAfterCancel => 'Terpotong Setelah Dibatalkan';

  @override
  String get actionMarkRefunded => 'Tandai Sudah Refund';

  @override
  String get actionAcknowledge => 'Konfirmasi & Rekonsiliasi';

  @override
  String get moneyReturnUnconfirmed => 'Pengembalian Uang Belum Pasti';

  @override
  String get approveVoid => 'Setujui Void';

  @override
  String get approveVoidSummary => 'Batalkan penjualan ini dan kembalikan semua uang.';

  @override
  String get approveRefund => 'Setujui Refund';

  @override
  String get approveRefundSummary => 'Kembalikan uang penjualan ini ke pelanggan.';

  @override
  String get returningMoney => 'Mengembalikan Uang';

  @override
  String get returningMoneyMessage => 'Menunggu bank. Jangan tutup layar ini.';

  @override
  String get returnOnTerminal => 'Gunakan Terminal Kartu';

  @override
  String get terminalReference => 'Nomor referensi di slip terminal';

  @override
  String get terminalReferenceRequired => 'Masukkan nomor referensi dari slip terminal.';

  @override
  String get confirmReturn => 'Konfirmasi';

  @override
  String get saleVoided => 'Penjualan Sudah Di-void';

  @override
  String get saleRefunded => 'Refund Selesai';

  @override
  String get saleReversedMessage => 'Penjualan dan catatannya sudah diperbarui.';

  @override
  String get moneyPartlyReturned => 'Baru Sebagian Uang Dikembalikan';

  @override
  String get moneyNotReturned => 'Belum Selesai';

  @override
  String get handBackCash => 'Serahkan uang tunai';

  @override
  String get returnedAsCredit => 'Kembali sebagai kredit booking';

  @override
  String get bankUnconfirmed =>
      'Bank belum memberi kepastian. Uang mungkin sudah dikirim, jadi coba lagi dari tab Exception. Pelanggan tidak akan dibayar dua kali.';

  @override
  String get bankRefused =>
      'Bank menolak mengembalikan pembayaran ini. Tidak ada uang yang dikembalikan.';

  @override
  String get cardNotConfirmed =>
      'Pembayaran kartu belum dipastikan kembali. Coba lagi setelah ada slip dari terminal.';

  @override
  String get reversalNotAllowed =>
      'Jumlah ini tidak bisa dikembalikan lagi. Buka lagi penjualannya untuk memeriksa.';

  @override
  String get reversalNotSaved =>
      'Penjualan tidak bisa diperbarui. Buka lagi sebelum mengembalikan uang.';

  @override
  String voidOnTerminal(String amount, String card) =>
      'Void $amount untuk $card di terminal kartu. Lalu ketik nomor referensi dari slip.';

  @override
  String refundOnTerminal(String amount, String card) =>
      'Refund $amount ke $card di terminal kartu. Lalu ketik nomor referensi dari slip.';
}
