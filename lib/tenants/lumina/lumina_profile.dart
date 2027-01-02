import 'package:flutter/material.dart';
import 'package:pos/core/copy/localized_pos_copy.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/tenants/pos_tenant_profile.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';

abstract final class LuminaProfile {
  static const PosTokenSet _tokens = PosTokenSet(
    palette: PosPalette(
      primary: Color(0xFF7B3F6B),
      primaryContainer: Color(0xFFF5E6F0),
      onPrimaryContainer: Color(0xFF47203C),
      surface: Color(0xFFFAF7F2),
      surfaceSubtle: Color(0xFFF1ECE4),
      outline: Color(0xFFC9C1B6),
      outlineVariant: Color(0xFFE6DFD5),
    ),
    typography: PosTypeScale(
      displayFontFamily: 'LuminaDisplay',
      displayFontFallback: <String>['PosDisplay'],
      sansFontFamily: 'LuminaSans',
      sansFontFallback: <String>['PosSans'],
    ),
    radii: PosRadiusScale(sm: 10, control: 16, card: 22, sheet: 28, heroCard: 32),
  );

  static const PosTenantProfile profile = PosTenantProfile(
    id: 'lumina',
    appTitle: 'Salon Desk',
    tokens: _tokens,
    copy: LocalizedPosCopy(
      english: PosCopy(
        registerTitle: 'Front Desk',
        cartTitle: 'Service Ticket',
        selfCheckoutCartTitle: 'Selected Treatments',
        clearCartLabel: 'Clear Ticket',
        selfCheckoutClearCartLabel: 'Clear Selection',
        bookingNoun: 'Appointment',
        holdOrderLabel: 'Save Visit',
        heldOrdersLabel: 'Saved Visits',
        splitPaymentLabel: 'Split Ticket',
        chargeLabel: 'Settle Ticket',
        selfCheckoutChargeLabel: 'Confirm & Pay',
        mobileDockLabel: 'Review Ticket',
        selfCheckoutMobileDockLabel: 'Review Treatments',
        emptyCartTitle: 'No treatments added',
        emptyCartMessage: 'Select a service or look up a client appointment to start a ticket.',
        selfCheckoutEmptyCartTitle: 'Select your first treatment',
        selfCheckoutEmptyCartMessage: 'Tap any service on the left to add it to your visit.',
        searchHint: 'Search treatments, spa, or stylists',
        selfCheckoutSearchHint: 'Search treatments, spa, or stylists',
        allCategoriesLabel: 'All Services',
        couponLabel: 'Voucher / Promo',
        subtotalLabel: 'Services Subtotal',
        totalLabel: 'Total Due',
        paymentModalTitle: 'Settle Service Ticket',
        selfCheckoutWelcomeSubtitle: 'Tap a treatment or service to begin your visit',
      ),
      indonesian: PosCopy(
        cartTitle: 'Service Ticket',
        registerTitle: 'Front Desk',
        selfCheckoutCartTitle: 'Treatment Pilihan',
        clearCartLabel: 'Kosongkan Tiket',
        selfCheckoutClearCartLabel: 'Hapus Pilihan',
        bookingNoun: 'Appointment',
        holdOrderLabel: 'Simpan Kunjungan',
        heldOrdersLabel: 'Kunjungan Tersimpan',
        splitPaymentLabel: 'Split Tiket',
        chargeLabel: 'Bayar Tiket',
        selfCheckoutChargeLabel: 'Konfirmasi & Bayar',
        mobileDockLabel: 'Cek Tiket',
        selfCheckoutMobileDockLabel: 'Cek Treatment',
        emptyCartTitle: 'Belum ada treatment',
        emptyCartMessage: 'Pilih layanan atau cari appointment klien untuk mulai tiket.',
        selfCheckoutEmptyCartTitle: 'Pilih treatment pertama',
        selfCheckoutEmptyCartMessage: 'Tap layanan di sebelah kiri untuk menambahkannya.',
        catalogTabLabel: 'Katalog',
        searchHint: 'Cari treatment, spa, atau stylist',
        selfCheckoutSearchHint: 'Cari treatment, spa, atau stylist',
        allCategoriesLabel: 'Semua Layanan',
        couponLabel: 'Voucher / Promo',
        subtotalLabel: 'Subtotal Layanan',
        totalLabel: 'Total Bayar',
        paymentModalTitle: 'Bayar Service Ticket',
        selfCheckoutWelcomeSubtitle: 'Tap treatment atau layanan untuk mulai',
      ),
    ),
    enabledCapabilities: <String>[
      'lumina_booking_lookup',
      'lumina_product_card',
      'cart_items',
      'coupon_redeem',
      'rail_qris',
      'rail_edc_card',
    ],
    allowSplitPayment: false,
    allowResellerSales: false,
  );
}
