import 'package:flutter/material.dart';
import 'package:pos/core/copy/localized_pos_copy.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/tenants/pos_tenant_profile.dart';
import 'package:pos/core/theme/pos_palette.dart';

final class LuminaProfile {
  const LuminaProfile._();

  static final PosPalette _palette = PosPalette.defaults.copyWith(
    primary: const Color(0xFF0F766E),
    onPrimary: const Color(0xFFFFFFFF),
    primaryContainer: const Color(0xFFCCFBF1),
    onPrimaryContainer: const Color(0xFF134E4A),
  );

  static final PosTenantProfile profile = PosTenantProfile(
    id: 'lumina',
    appTitle: 'Salon Desk',
    palette: _palette,
    copy: const LocalizedPosCopy(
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
    enabledCapabilities: const <String>[
      'lumina_booking_lookup',
      'coupon_redeem',
      'rail_qris',
      'rail_edc_card',
    ],
    allowSplitPayment: false,
  );
}
