import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/domain/enums/app_language.dart';

final class LocalizedPosCopy {
  const LocalizedPosCopy({required this.english, required this.indonesian});

  static const LocalizedPosCopy defaults = LocalizedPosCopy(
    english: PosCopy.defaults,
    indonesian: PosCopy(
      registerTitle: 'Kasir',
      cartTitle: 'Order Saat Ini',
      selfCheckoutCartTitle: 'Keranjang Anda',
      clearCartLabel: 'Kosongkan Keranjang',
      selfCheckoutClearCartLabel: 'Mulai Ulang',
      heldOrdersLabel: 'Di-hold',
      chargeLabel: 'Bayar',
      selfCheckoutChargeLabel: 'Bayar Sekarang',
      mobileDockLabel: 'Cek Keranjang',
      selfCheckoutMobileDockLabel: 'Lihat Keranjang & Bayar',
      emptyCartTitle: 'Keranjang masih kosong',
      emptyCartMessage: 'Pilih produk atau masukkan jumlah manual untuk mulai order.',
      resellerEmptyCartMessage: 'Pilih produk untuk mulai order.',
      selfCheckoutEmptyCartTitle: 'Scan item pertama untuk mulai',
      selfCheckoutEmptyCartMessage:
          'Scan barcode atau tap item di sebelah kiri untuk menambahkannya ke keranjang.',
      catalogTabLabel: 'Katalog',
      searchHint: 'Cari item atau SKU',
      selfCheckoutSearchHint: 'Cari item atau scan barcode',
      couponLabel: 'Voucher',
      allCategoriesLabel: 'Semua Item',
      paymentModalTitle: 'Pilih Metode Pembayaran',
      selfCheckoutWelcomeSubtitle: 'Scan atau tap item pertama untuk mulai',
    ),
  );

  final PosCopy english;
  final PosCopy indonesian;

  PosCopy forLanguage(AppLanguage language) => switch (language) {
    AppLanguage.english => english,
    AppLanguage.indonesian => indonesian,
  };
}
