import 'package:pos/core/copy/strings/notice_strings.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/notice.dart';

final class NoticeStringsId extends NoticeStrings {
  const NoticeStringsId();

  @override
  String text(Notice notice) => switch (notice.code) {
    NoticeCode.genericFailure => 'Terjadi kendala. Silakan coba lagi.',
    NoticeCode.couponCodeRequired => 'Masukkan kode voucher.',
    NoticeCode.couponUnavailable => 'Voucher belum bisa dicek sekarang.',
    NoticeCode.couponValidateFailed => 'Voucher gagal dicek. Coba lagi.',
    NoticeCode.couponNotFound => 'Kode voucher tidak ditemukan. Cek lagi kodenya.',
    NoticeCode.couponMinSpend =>
      'Minimal belanja ${amountText(notice)} untuk memakai ${notice.name}.',
    NoticeCode.couponNotApplicable => 'Voucher ini tidak bisa dipakai untuk order ini.',
    NoticeCode.couponUnreachable => 'Voucher belum bisa dicek sekarang. Coba lagi.',
    NoticeCode.couponInvalidResponse => 'Data voucher tidak terbaca. Coba lagi.',
    NoticeCode.bookingCodeRequired => 'Masukkan kode booking atau scan QR dengan HP.',
    NoticeCode.bookingLoadFailed => 'Detail booking gagal dimuat. Coba lagi.',
    NoticeCode.bookingNotFound => 'Booking "${notice.name}" tidak ditemukan.',
    NoticeCode.bookingInvalidCode => 'Kode booking salah. Cek lagi kodenya.',
    NoticeCode.bookingUnreachable => 'Booking belum bisa dicek sekarang. Coba lagi.',
    NoticeCode.bookingUnreadable => 'Detail booking tidak terbaca. Coba lagi.',
    NoticeCode.checkInFailed => 'Check-in gagal. Coba lagi.',
    NoticeCode.checkInAlreadyDone => 'Booking ini sudah check-in.',
    NoticeCode.checkInUnreachable => 'Check-in belum bisa diproses sekarang. Coba lagi.',
    NoticeCode.checkInUnreadable => 'Hasil check-in tidak terbaca. Coba lagi.',
    NoticeCode.receiptDestinationRequired => switch (notice.name) {
      'EMAIL' => 'Masukkan alamat email untuk kirim struk.',
      'SMS' => 'Masukkan nomor HP untuk kirim struk.',
      _ => 'Masukkan nomor WhatsApp untuk kirim struk.',
    },
    NoticeCode.receiptEmailInvalid => 'Masukkan alamat email yang benar.',
    NoticeCode.receiptPhoneInvalid => 'Masukkan nomor telepon yang benar.',
    NoticeCode.receiptRecipientInvalid => 'Cek lagi data penerima, lalu coba lagi.',
    NoticeCode.receiptSendFailed => 'Struk belum bisa dikirim sekarang. Coba lagi.',
    NoticeCode.receiptResponseInvalid => 'Respons server tidak terbaca. Coba lagi.',
    NoticeCode.vaUnavailable => 'Virtual Account belum bisa dibuat sekarang. Coba lagi.',
    NoticeCode.qrUnavailable => 'Kode QR belum bisa dibuat sekarang. Coba lagi.',
    NoticeCode.paymentNotCompleted => 'Pembayaran tidak berhasil. Coba lagi.',
    NoticeCode.paymentExpired => 'Pembayaran sudah kedaluwarsa. Mulai pembayaran baru.',
    NoticeCode.paymentStatusUnavailable =>
      'Status pembayaran belum bisa dicek sekarang. Coba lagi.',
    NoticeCode.splitNotReady => 'Split Payment tidak bisa dimulai. Kembali ke kasir dan coba lagi.',
    NoticeCode.splitPaymentFailed => 'Pembayaran ${notice.count} tidak berhasil.',
    NoticeCode.splitTotalMismatch =>
      'Jumlah pembayaran tidak sama dengan total order. Minta supervisor untuk cek.',
    NoticeCode.paymentSaveFailed =>
      'Order gagal disimpan, jadi pelanggan belum ditagih. Silakan coba lagi.',
    NoticeCode.splitSaveFailed =>
      'Pelanggan sudah membayar, tapi order belum tersimpan. '
          'Jangan tagih lagi. Coba simpan lagi.',
    NoticeCode.splitPaymentUnconfirmed =>
      'Pembayaran ${notice.count} mungkin sudah terpotong. '
          'Cek ke pelanggan atau supervisor sebelum menagih lagi.',
    NoticeCode.shiftAlreadyOpen => 'Masih ada shift aktif di terminal ini.',
    NoticeCode.bootDataFailed => 'Data terminal gagal dimuat. Coba lagi.',
    NoticeCode.clockResyncFailed => 'Jam server gagal disinkronkan. Coba lagi.',
    NoticeCode.badgeUnknown => 'Badge staf tidak dikenali di terminal ini.',
    NoticeCode.floatNegative => 'Modal awal tidak boleh minus.',
    NoticeCode.pinTryLater => 'PIN salah terlalu sering. Coba lagi dalam ${notice.count} detik.',
    NoticeCode.pinLockedOut => 'PIN salah terlalu sering. Minta bantuan supervisor.',
    NoticeCode.pinAttemptFailed => 'PIN salah. Percobaan ke-${notice.count} gagal.',
    NoticeCode.storeSettingsMissing =>
      'Pengaturan toko belum dimuat. Periksa koneksi, lalu coba lagi.',
    NoticeCode.shiftOpenFailed => 'Shift belum bisa dibuka sekarang. Coba lagi.',
    NoticeCode.lockSaveFailed => 'Terminal gagal dikunci. Coba lagi.',
    NoticeCode.unlockPinRequired => 'Masukkan PIN 6 angka untuk membuka kunci.',
    NoticeCode.pinIncorrect =>
      'PIN salah (${notice.name}). ${notice.count} kali lagi sebelum jeda 30 detik.',
    NoticeCode.ownerPinInvalid =>
      'PIN pemilik shift salah. Coba lagi atau pakai Supervisor Takeover.',
    NoticeCode.shiftResumeFailed => 'Shift belum bisa dilanjutkan sekarang. Coba lagi.',
    NoticeCode.takeoverRoleRequired => 'Ambil alih shift hanya bisa dilakukan supervisor.',
    NoticeCode.supervisorPinInvalid => 'PIN supervisor salah.',
    NoticeCode.takeoverFailed => 'Ambil alih shift gagal. Coba lagi.',
    NoticeCode.refundOutOfRange =>
      'Jumlah refund harus lebih dari nol dan paling banyak ${amountText(notice)}.',
    NoticeCode.reasonRequired => 'Pilih alasan dulu untuk lanjut.',
    NoticeCode.refundInvalid => 'Jumlah refund harus lebih dari 0 dan tidak melebihi batas refund.',
    NoticeCode.cardActivityCheckRequired =>
      'Konfirmasi pengecekan aktivitas kartu dulu sebelum otorisasi.',
    NoticeCode.supervisorPinRequired => 'Masukkan PIN supervisor 6 angka.',
    NoticeCode.elevationRoleRequired =>
      'Harus supervisor. PIN staf tidak bisa mengotorisasi tindakan ini.',
    NoticeCode.overrideNotSetUp =>
      'Buka kunci dengan QR supervisor belum diaktifkan di terminal ini.',
    NoticeCode.overrideUnreadable => 'QR ini bukan QR override supervisor yang valid.',
    NoticeCode.overrideOtherTerminal => 'QR override ini untuk terminal lain.',
    NoticeCode.overrideAlreadyUsed => 'QR override ini sudah pernah dipakai.',
    NoticeCode.overrideRejected => 'QR override supervisor ditolak.',
    NoticeCode.recoveryScanning => 'Mengecek pembayaran yang belum selesai.',
    NoticeCode.recoveryNone => 'Tidak ada pembayaran yang belum selesai.',
    NoticeCode.recoveryDetected =>
      'Ada pembayaran yang belum selesai. Cek statusnya dulu sebelum lanjut.',
    NoticeCode.recoveryInquiring => 'Mengecek status pembayaran.',
    NoticeCode.recoveryStillPending =>
      'Pembayaran masih diproses. Cek lagi, atau tunggu bypass supervisor.',
    NoticeCode.recoveryStale => 'Status pembayaran belum diperbarui. Cek lagi.',
    NoticeCode.recoveryResolvedPaid => 'Pembayaran terkonfirmasi sudah dibayar.',
    NoticeCode.recoveryResolvedUnpaid => 'Pembayaran terkonfirmasi tidak ditagihkan.',
    NoticeCode.recoveryRemaining => 'Status pembayaran sudah jelas. Sisa ${notice.count}.',
    NoticeCode.recoveryUnreachable =>
      'Status pembayaran gagal dicek. Coba lagi, atau pakai Bypass Supervisor setelah 15 detik.',
    NoticeCode.recoveryDeferred => 'Dipindahkan ke daftar exception oleh ${notice.name}.',
    NoticeCode.bookingListUnavailable =>
      'Daftar appointment hari ini belum bisa dimuat. Coba lagi.',
    NoticeCode.bookingListUnreadable => 'Daftar appointment hari ini tidak terbaca. Coba lagi.',
    NoticeCode.resellerBookingNotCreated =>
      'Pelanggan sudah membayar, tetapi booking belum siap. Jangan tagih lagi. Kami akan terus mencoba.',
    NoticeCode.resellerBookingNotSaved => 'Booking belum dibuat. Cek koneksi, lalu coba lagi.',
    NoticeCode.resellerSalesUnavailable =>
      'Sambungkan ke internet untuk melihat penjualan terbaru Anda.',
    NoticeCode.resellerSignInExpired => 'Sesi masuk Anda sudah berakhir. Keluar, lalu masuk lagi.',
    NoticeCode.resellerSignInRefused => 'Kode reseller atau PIN salah.',
    NoticeCode.resellerSignInUnavailable =>
      'Belum bisa masuk sekarang. Cek koneksi, lalu coba lagi.',
  };
}
