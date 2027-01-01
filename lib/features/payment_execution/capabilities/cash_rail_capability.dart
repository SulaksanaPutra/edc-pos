import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/context/payment_rail_availability.dart';
import 'package:pos/core/capabilities/context/payment_rail_context.dart';
import 'package:pos/core/capabilities/contracts/payment_rail_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/tender_type.dart';

final class CashRailCapability implements PaymentRailCapability {
  const CashRailCapability();

  @override
  String get id => 'rail_cash';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{AccessMode.cashierAdmin};

  @override
  TenderType get tenderType => TenderType.cash;

  @override
  IconData get icon => LucideIcons.banknote;

  @override
  String title(PaymentRailContext context) => context.commonStrings.cash;

  @override
  PaymentRailAvailability evaluateAvailability(PaymentRailContext context) {
    if (!context.accessMode.isCashierAdmin) {
      return PaymentRailAvailability.hidden;
    }
    return PaymentRailAvailability.available;
  }
}
