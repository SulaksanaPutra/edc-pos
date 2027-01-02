import 'package:pos/core/copy/localized_pos_copy.dart';
import 'package:pos/core/tenants/pos_tenant_profile.dart';

abstract final class DefaultProfile {
  static const PosTenantProfile profile = PosTenantProfile(
    id: 'default',
    appTitle: 'POS',
    copy: LocalizedPosCopy.defaults,
    enabledCapabilities: <String>[
      'sku_scanner',
      'booking_lookup',
      'held_orders',
      'coupon_redeem',
      'custom_keypad',
      'product_card',
      'cart_items',
      'rail_edc_card',
      'rail_qris',
      'rail_virtual_account',
      'rail_cash',
    ],
  );
}
