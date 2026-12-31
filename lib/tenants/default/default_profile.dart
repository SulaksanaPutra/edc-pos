import 'package:pos/core/copy/localized_pos_copy.dart';
import 'package:pos/core/tenants/pos_tenant_profile.dart';
import 'package:pos/core/theme/pos_palette.dart';

final class DefaultProfile {
  const DefaultProfile._();

  static const PosTenantProfile profile = PosTenantProfile(
    id: 'default',
    appTitle: 'POS',
    palette: PosPalette.defaults,
    copy: LocalizedPosCopy.defaults,
    enabledCapabilities: <String>[
      'sku_scanner',
      'booking_lookup',
      'held_orders',
      'coupon_redeem',
      'custom_keypad',
      'rail_edc_card',
      'rail_qris',
      'rail_virtual_account',
      'rail_cash',
    ],
  );
}
