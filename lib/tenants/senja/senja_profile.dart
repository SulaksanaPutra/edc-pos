import 'package:flutter/material.dart';
import 'package:pos/core/copy/localized_pos_copy.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/tenants/pos_tenant_profile.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';

abstract final class SenjaProfile {
  static const PosTokenSet _tokens = PosTokenSet(
    palette: PosPalette(
      primary: Color(0xFF613910),
      primaryContainer: Color(0xFFF1E6DA),
      onPrimaryContainer: Color(0xFF3A2209),
      surface: Color(0xFFF7F2EA),
      surfaceSubtle: Color(0xFFEFE8DC),
      outline: Color(0xFFCDC2B2),
      outlineVariant: Color(0xFFE6DDCF),
      onSurfaceVariant: Color(0xFF5F6068),
      warning: Color(0xFFFFB747),
    ),
    radii: PosRadiusScale(sm: 12, control: 20, card: 20, sheet: 28, heroCard: 28),
  );

  static const PosTenantProfile profile = PosTenantProfile(
    id: 'senja',
    appTitle: 'Pool Desk',
    tokens: _tokens,
    copy: LocalizedPosCopy(
      english: PosCopy(
        registerTitle: 'Day Club',
        cartTitle: 'Guest Tab',
        selfCheckoutCartTitle: 'Your Tab',
        clearCartLabel: 'Clear Tab',
        bookingNoun: 'Seat Booking',
        holdOrderLabel: 'Keep Tab Open',
        heldOrdersLabel: 'Open Tabs',
        splitPaymentLabel: 'Split Tab',
        chargeLabel: 'Close Tab',
        mobileDockLabel: 'Review Tab',
        selfCheckoutMobileDockLabel: 'View Tab & Pay',
        emptyCartTitle: 'Nothing on this tab',
        emptyCartMessage: 'Add food or drinks, or look up a seat booking to use its credit.',
        selfCheckoutEmptyCartTitle: 'Choose your first item',
        selfCheckoutEmptyCartMessage: 'Tap any food or drink on the left to add it to your tab.',
        catalogTabLabel: 'Menu',
        searchHint: 'Search food, drinks, or SKU',
        selfCheckoutSearchHint: 'Search food and drinks',
        paymentModalTitle: 'Close Guest Tab',
        selfCheckoutWelcomeSubtitle: 'Tap any food or drink to begin',
      ),
      indonesian: PosCopy(
        registerTitle: 'Day Club',
        cartTitle: 'Tab Tamu',
        selfCheckoutCartTitle: 'Tab Anda',
        clearCartLabel: 'Kosongkan Tab',
        selfCheckoutClearCartLabel: 'Mulai Ulang',
        bookingNoun: 'Booking Kursi',
        holdOrderLabel: 'Simpan Tab',
        heldOrdersLabel: 'Tab Terbuka',
        splitPaymentLabel: 'Split Tab',
        chargeLabel: 'Tutup Tab',
        selfCheckoutChargeLabel: 'Bayar Sekarang',
        mobileDockLabel: 'Cek Tab',
        selfCheckoutMobileDockLabel: 'Lihat Tab & Bayar',
        emptyCartTitle: 'Tab masih kosong',
        emptyCartMessage: 'Tambahkan makanan atau minuman, atau cari booking kursi.',
        selfCheckoutEmptyCartTitle: 'Pilih item pertama',
        selfCheckoutEmptyCartMessage: 'Tap makanan atau minuman di kiri untuk menambahkannya.',
        catalogTabLabel: 'Menu',
        searchHint: 'Cari makanan, minuman, atau SKU',
        selfCheckoutSearchHint: 'Cari makanan dan minuman',
        allCategoriesLabel: 'Semua Item',
        couponLabel: 'Kupon',
        paymentModalTitle: 'Tutup Tab Tamu',
        selfCheckoutWelcomeSubtitle: 'Tap makanan atau minuman untuk mulai',
      ),
    ),
    enabledCapabilities: <String>[
      'booking_lookup',
      'held_orders',
      'coupon_redeem',
      'custom_keypad',
      'product_card',
      'rail_edc_card',
      'rail_qris',
      'rail_virtual_account',
      'rail_cash',
    ],
    allowResellerSales: false,
  );
}
