import 'package:pos/core/copy/strings/reseller_strings.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';

final class ResellerStringsId extends ResellerStrings {
  const ResellerStringsId();

  @override
  String get signInTitle => 'Masuk Reseller';

  @override
  String get codeLabel => 'Kode reseller';

  @override
  String get codeHint => 'mis. RS-123';

  @override
  String get pinLabel => 'PIN 6 angka';

  @override
  String get signIn => 'Masuk';

  @override
  String get sessionTitle => 'Sesi Reseller';

  @override
  String get signOut => 'Keluar';

  @override
  String get bookingTitle => 'Detail Booking';

  @override
  String get customerName => 'Nama pelanggan';

  @override
  String get date => 'Tanggal';

  @override
  String get time => 'Jam';

  @override
  String get selectDate => 'Pilih tanggal';

  @override
  String get selectTime => 'Pilih jam';

  @override
  String get today => 'Hari ini';

  @override
  String get tomorrow => 'Besok';

  @override
  String get optionalNote => 'Catatan (opsional)';

  @override
  String get noteHint => 'mis. Jemput di hotel';

  @override
  String get timePast => 'Jam ini sudah lewat. Pilih jam yang lebih baru.';

  @override
  String get continueToPayment => 'Lanjut ke Pembayaran';

  @override
  String get bookingCode => 'Kode Booking';

  @override
  String get creatingBooking => 'Membuat booking…';

  @override
  String get mySales => 'Penjualan Saya';

  @override
  String get todaySales => 'Penjualan hari ini';

  @override
  String get todayCommission => 'Komisi hari ini';

  @override
  String get recentSales => 'Penjualan Terbaru';

  @override
  String get commission => 'Komisi';

  @override
  String get commissionReversed => 'Komisi ditarik kembali';

  @override
  String get refunded => 'Sudah di-refund';

  @override
  String get partlyRefunded => 'Di-refund sebagian';

  @override
  String get noSales => 'Belum ada penjualan';

  @override
  String get noSalesHint => 'Booking yang Anda jual akan muncul di sini.';

  @override
  String get salesUnavailable => 'Penjualan tidak bisa ditampilkan';

  @override
  String get loadingSales => 'Memuat penjualan Anda';

  @override
  String get refreshSales => 'Muat ulang';

  @override
  String get payment => 'Pembayaran';

  @override
  String get payNow => 'Bayar sekarang';

  @override
  String get payAtCheckIn => 'Bayar saat check-in';

  @override
  String get couponNeedsFullPayment => 'Order dengan voucher dibayar lunas sekarang.';

  @override
  String get createBooking => 'Buat Booking';

  @override
  String get bookingCreated => 'Booking Dibuat';

  @override
  String get partlyPaid => 'Dibayar sebagian';

  @override
  String get fullyPaid => 'Lunas';

  @override
  String get notPaidYet => 'Belum dibayar';

  @override
  String get paidSoFar => 'Sudah dibayar';

  @override
  String get commissionPending => 'Komisi setelah check-in';

  @override
  String get partAmountMissing => 'Masukkan jumlahnya.';

  @override
  String partAmountTooHigh(String total) => 'Masukkan kurang dari $total.';

  @override
  String paymentPlan(ResellerPaymentPlan plan) => switch (plan) {
    ResellerPaymentPlan.full => 'Bayar Lunas',
    ResellerPaymentPlan.partial => 'Bayar Sebagian',
    ResellerPaymentPlan.atCheckIn => 'Saat Check-in',
  };
}
