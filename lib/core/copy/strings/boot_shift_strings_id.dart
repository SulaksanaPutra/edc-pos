import 'package:pos/core/copy/strings/boot_shift_strings.dart';

final class BootShiftStringsId extends BootShiftStrings {
  const BootShiftStringsId();

  @override
  String get openShift => 'Buka Shift';

  @override
  String get login => 'Login';

  @override
  String get openShiftSubtitle => 'Cek profil dan modal awal di laci kas untuk mulai.';

  @override
  String get operatorCaption => 'OPERATOR';

  @override
  String get scanBadge => 'Scan QR badge staf';

  @override
  String get continueAsGuest => 'Lanjut sebagai Tamu';

  @override
  String get continueAsReseller => 'Lanjut sebagai Reseller';

  @override
  String get editFloat => 'Ubah Modal Awal';

  @override
  String get floatCaption => 'MODAL AWAL';

  @override
  String get editFloatAmount => 'Ubah jumlah modal awal';

  @override
  String defaultFloat(String amount) => 'Default $amount';

  @override
  String get priorDrop => 'Setoran Terakhir';

  @override
  String get floatInvalid => 'Masukkan jumlah Rupiah yang benar, tanpa minus.';

  @override
  String get floatField => 'Modal awal';

  @override
  String get applyFloat => 'Pakai Modal Ini';

  @override
  String get enterPasscode => 'Masukkan PIN 6 Angka';

  @override
  String get enterPasscodeHint => 'Masukkan PIN Anda untuk buka shift.';

  @override
  String get shuffle => 'Acak';

  @override
  String get shuffled => 'Diacak';

  @override
  String get tampered => 'Masalah Keamanan: Perangkat Tidak Aman';

  @override
  String get tamperedMessage =>
      'Pengecekan keamanan perangkat atau SIM gagal. Terminal ini dikunci untuk perlindungan.';

  @override
  String get clockSkewTitle => 'Selisih Jam Melebihi Batas (>2,0 dtk)';

  @override
  String clockSkewMessage(int drift) =>
      'Jam terminal selisih ${drift}ms. Sinkronkan jam server untuk bisa login.';

  @override
  String get resyncClock => 'Sinkronkan Jam Server';

  @override
  String get selectOperator => 'Pilih operator';

  @override
  String operatorNamed(String name, String role) => 'Operator $name, $role';

  @override
  String get closeOperatorList => 'Tutup daftar operator';

  @override
  String get roleStaff => 'Staf';

  @override
  String get roleSupervisor => 'Supervisor';

  @override
  String get roleGuest => 'Tamu';

  @override
  String get roleReseller => 'Reseller';

  @override
  String get terminalHealth => 'Kondisi Terminal';

  @override
  String get integrityAlert => 'Peringatan Keamanan';

  @override
  String get edcOffline => 'EDC Offline';

  @override
  String get clockSkew => 'Selisih Jam';

  @override
  String get paymentRecovery => 'Cek Pembayaran';

  @override
  String get printerFault => 'Printer Bermasalah';

  @override
  String get coreChecks => 'Pengecekan Utama';

  @override
  String get deviceIntegrity => 'Keamanan Perangkat';

  @override
  String get simBinding => 'Kecocokan Perangkat & SIM';

  @override
  String get clockSync => 'Sinkronisasi Jam Server';

  @override
  String get transactionJournal => 'Catatan Transaksi';

  @override
  String get verified => 'Aman';

  @override
  String get violation => 'Bermasalah';

  @override
  String get attentionRequired => 'Perlu Dicek';

  @override
  String get securityViolation => 'Masalah Keamanan';

  @override
  String get matched => 'Cocok';

  @override
  String get mismatch => 'Tidak Cocok';

  @override
  String get reverify => 'Cek Ulang';

  @override
  String get skewOver => 'Selisih > 2,0 dtk';

  @override
  String get synced => 'Sinkron';

  @override
  String get clean => 'Bersih';

  @override
  String unresolved(int count) => '$count belum selesai';

  @override
  String get peripherals => 'Perangkat Tambahan';

  @override
  String get edcTerminal => 'Terminal EDC';

  @override
  String get receiptPrinter => 'Printer Struk';

  @override
  String get checking => 'Mengecek...';

  @override
  String get skewExceeds => 'Selisih Lebih dari 2,0 dtk';

  @override
  String syncedWithin(String seconds) => 'Sinkron · +/-$seconds dtk';

  @override
  String get cleanPending => 'Bersih · 0 tertunda';

  @override
  String get securityCheckExpired => 'Pengecekan keamanan kedaluwarsa';

  @override
  String securityCheckValid(int hours) => 'Pengecekan keamanan berlaku $hours jam';

  @override
  String modelChecking(String model) => '$model (Mengecek...)';

  @override
  String modelConnected(String model) => '$model (Terhubung)';

  @override
  String modelReconnecting(String model) => '$model (Menghubungkan lagi)';

  @override
  String get disconnected => 'Tidak Terhubung';

  @override
  String modelPaperOk(String model) => '$model (Kertas OK)';

  @override
  String get edcConnectedModel => 'Terminal EDC';

  @override
  String get edcOfflineModel => 'Terminal EDC Offline';

  @override
  String get runQuickCheck => 'Cek Sekarang';

  @override
  String get databaseSync => 'Database & Sinkronisasi';

  @override
  String get connectionType => 'Koneksi Realtime';

  @override
  String get syncStatus => 'Status Sinkronisasi';

  @override
  String get live => 'Live';

  @override
  String autoCheck(int seconds) => 'Tiap $seconds dtk';

  @override
  String get offlineTransport => 'Offline';

  @override
  String get standby => 'Standby';

  @override
  String syncCompleted(int count) => '$count selesai';

  @override
  String syncedCount(int count) => '$count sinkron';

  @override
  String get syncNow => 'Sinkronkan';

  @override
  String get resetData => 'Reset Data Lokal';

  @override
  String get resetDataMessage =>
      'Semua data shift, order, katalog, dan operator di terminal ini akan dihapus, lalu data terbaru diunduh dari server. Lanjutkan?';

  @override
  String resetDone(int items, int operators) =>
      'Data lokal sudah di-reset ($items item, $operators operator).';

  @override
  String get resetFailed => 'Reset data lokal gagal. Data lama tetap tersimpan.';

  @override
  String get resettingData => 'Mereset Data Lokal';

  @override
  String get stepSettings => 'Unduh Pengaturan Terminal';

  @override
  String get stepOperators => 'Unduh Operator Aktif';

  @override
  String get stepCatalog => 'Unduh Katalog Produk';

  @override
  String get stepSave => 'Simpan ke Terminal Ini';

  @override
  String get provisioning => 'Persiapan & Sinkronisasi Terminal';

  @override
  String get rowStorage => 'Penyimpanan Lokal';

  @override
  String get rowSettings => 'Pengaturan Terminal';

  @override
  String get rowOperators => 'Operator Aktif';

  @override
  String get rowCatalog => 'Katalog Produk';

  @override
  String get retrySync => 'Sinkron Lagi';

  @override
  String get continueOffline => 'Lanjut Offline';

  @override
  String get syncIdle => 'Menyiapkan terminal...';

  @override
  String get syncOpening => 'Membuka data lokal...';

  @override
  String get syncSettings => 'Memuat pengaturan terminal...';

  @override
  String get syncOperators => 'Memuat operator aktif...';

  @override
  String get syncCatalog => 'Memuat katalog produk...';

  @override
  String get syncSaving => 'Menyimpan data ke terminal ini...';

  @override
  String syncDone(int items, int operators) => '$items item dan $operators operator sudah sinkron.';

  @override
  String offlineReady(int items) => 'Data lokal siap ($items item).';

  @override
  String get serverUnreachable => 'Tidak bisa terhubung ke server.';

  @override
  String get connectionTimedOut => 'Koneksi Terputus';

  @override
  String get syncUnavailable => 'Sinkronisasi Tidak Tersedia';

  @override
  String get checkConnection => 'Cek koneksi internet lalu coba lagi, atau lanjut kerja offline.';

  @override
  String get terminalLocked => 'Terminal Terkunci';

  @override
  String get chooseUnlock => 'Pilih cara membuka kunci kasir ini.';

  @override
  String get ownerUnlock => 'Buka Kunci Sendiri';

  @override
  String get supervisorTakeover => 'Ambil Alih Supervisor';

  @override
  String get takeoverMessage => 'Operator shift aktif akan diganti dan tercatat di audit.';

  @override
  String get unlockTerminal => 'Buka Kunci Terminal';

  @override
  String get authorizeTakeover => 'Setujui Ambil Alih';

  @override
  String get tooManyAttempts => 'Terlalu Banyak Percobaan';

  @override
  String get supervisorQrRequired => 'Perlu QR supervisor untuk membuka kunci.';

  @override
  String supervisorQrRequiredFor(String terminal) =>
      'Perlu QR supervisor untuk membuka kunci ($terminal).';

  @override
  String get waitForTimer => 'Coba lagi setelah waktu habis.';

  @override
  String get wrongPinsWait => 'PIN salah terlalu sering. Coba lagi dalam 5 menit.';

  @override
  String lockoutRemaining(String time) => 'Sisa waktu terkunci $time';

  @override
  String get overrideRejected => 'Override Ditolak';

  @override
  String get scanOverrideQr => 'Scan QR Override';

  @override
  String get unresolvedPayment => 'Ada Pembayaran yang Belum Selesai';

  @override
  String get unresolvedPaymentMessage =>
      'Pembayaran sebelumnya belum selesai saat terminal dimatikan. Cek statusnya sebelum buka shift.';

  @override
  String get transactionAmount => 'Jumlah Transaksi';

  @override
  String get cleared => 'Selesai';

  @override
  String get timestamp => 'Waktu';

  @override
  String get notAvailable => '-';

  @override
  String get internalReference => 'Referensi Internal';

  @override
  String get terminalId => 'ID Terminal';

  @override
  String get inquiryDelayed => 'Pengecekan Tertunda';

  @override
  String get recoveryStatus => 'Status Pengecekan';

  @override
  String get checkingPayment => 'Mengecek Status Pembayaran...';

  @override
  String get checkPaymentStatus => 'Cek Status Pembayaran';

  @override
  String get acknowledgeContinue => 'Konfirmasi & Lanjut';

  @override
  String get exceptionBypass => 'Bypass Supervisor';

  @override
  String exceptionBypassIn(int seconds) => 'Bypass Supervisor ($seconds dtk)';

  @override
  String get reasonCode => 'Alasan';

  @override
  String get reasonDefective => 'Produk Rusak';

  @override
  String get reasonCancellation => 'Dibatalkan Pelanggan';

  @override
  String get reasonDuplicate => 'Tagihan Dobel';

  @override
  String get reasonFraud => 'Dugaan Fraud';

  @override
  String get reasonVariance => 'Selisih EOD Disetujui';

  @override
  String get reasonDeferred => 'Pengecekan Pembayaran Ditunda';

  @override
  String refundField(String amount) => 'Jumlah refund (Maks $amount)';

  @override
  String get cardActivityTitle => 'Aktivitas Kartu Tidak Biasa';

  @override
  String get cardActivityMessage =>
      'Kartu ini dipakai berkali-kali dalam waktu singkat. Pastikan Anda sudah mengecek pelanggan dan aktivitas terminal.';

  @override
  String get cardActivityConfirm => 'Saya sudah mengecek aktivitas kartu ini';

  @override
  String get continueToPin => 'Lanjut ke PIN';

  @override
  String get enterSupervisorPin => 'Masukkan PIN Supervisor';

  @override
  String get authorizeAction => 'Setujui';

  @override
  String get selfCheckoutNotReady => 'Terminal belum siap untuk self-checkout.';

  @override
  String get selfCheckoutFailed => 'Self-checkout gagal dibuka. Coba lagi.';
}
