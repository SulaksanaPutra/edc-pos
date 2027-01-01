import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/context/payment_rail_availability.dart';
import 'package:pos/core/capabilities/context/payment_rail_context.dart';
import 'package:pos/core/capabilities/contracts/payment_rail_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/tender_type.dart';

final class EdcCardRailCapability implements PaymentRailCapability {
  const EdcCardRailCapability();

  @override
  String get id => 'rail_edc_card';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{
    AccessMode.cashierAdmin,
    AccessMode.selfCheckout,
  };

  @override
  TenderType get tenderType => TenderType.edcCard;

  @override
  IconData get icon => LucideIcons.creditCard;

  @override
  String title(PaymentRailContext context) => switch (context.accessMode) {
    AccessMode.cashierAdmin || AccessMode.reseller => context.paymentStrings.edcCardChipOrTap,
    AccessMode.selfCheckout => context.paymentStrings.card,
  };

  @override
  PaymentRailAvailability evaluateAvailability(PaymentRailContext context) {
    final enabled = context.isEdcConnected && (context.isOnline || !context.isOfflineCapReached);
    final subtitle = !context.isEdcConnected
        ? context.paymentStrings.edcDisconnected
        : (!context.isOnline && context.isOfflineCapReached
              ? context.paymentStrings.offlineCapReached
              : null);
    return PaymentRailAvailability(visible: true, enabled: enabled, subtitle: subtitle);
  }
}
