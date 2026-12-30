import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/tenants/pos_tenant_profile.dart';

final class RetailDefaultProfile {
  const RetailDefaultProfile._();

  static const PosTenantProfile profile = PosTenantProfile(
    id: 'retail_default',
    appTitle: 'POS',
    palette: PosPalette.defaults,
    copy: PosCopy.defaults,
    enabledRegisterCapabilities: <String>[
      'sku_scanner',
      'booking_lookup',
      'held_orders',
      'coupon_redeem',
      'custom_keypad',
    ],
    enabledPaymentRails: <String>[
      'rail_edc_card',
      'rail_qris',
      'rail_virtual_account',
      'rail_cash',
    ],
  );
}
