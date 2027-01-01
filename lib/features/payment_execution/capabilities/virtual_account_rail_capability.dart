import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/context/payment_rail_availability.dart';
import 'package:pos/core/capabilities/context/payment_rail_context.dart';
import 'package:pos/core/capabilities/contracts/payment_rail_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/tender_type.dart';

final class VirtualAccountRailCapability implements PaymentRailCapability {
  const VirtualAccountRailCapability();

  @override
  String get id => 'rail_virtual_account';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{
    AccessMode.cashierAdmin,
    AccessMode.selfCheckout,
    AccessMode.reseller,
  };

  @override
  TenderType get tenderType => TenderType.virtualAccount;

  @override
  IconData get icon => LucideIcons.landmark;

  @override
  String title(PaymentRailContext context) => context.commonStrings.virtualAccount;

  @override
  PaymentRailAvailability evaluateAvailability(PaymentRailContext context) {
    return PaymentRailAvailability(
      visible: true,
      enabled: context.isOnline,
      subtitle: context.isOnline ? null : context.paymentStrings.unavailableOffline,
    );
  }
}
