import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/context/payment_rail_availability.dart';
import 'package:pos/core/capabilities/context/payment_rail_context.dart';
import 'package:pos/core/capabilities/contracts/payment_rail_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/tender_type.dart';

final class QrisRailCapability implements PaymentRailCapability {
  const QrisRailCapability();

  @override
  String get id => 'rail_qris';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{
    AccessMode.cashierAdmin,
    AccessMode.selfCheckout,
    AccessMode.reseller,
  };

  @override
  TenderType get tenderType => TenderType.qris;

  @override
  IconData get icon => LucideIcons.qrCode;

  @override
  String title(PaymentRailContext context) => switch (context.accessMode) {
    AccessMode.cashierAdmin || AccessMode.reseller => context.paymentStrings.dynamicQris,
    AccessMode.selfCheckout => context.commonStrings.qris,
  };

  @override
  PaymentRailAvailability evaluateAvailability(PaymentRailContext context) {
    return PaymentRailAvailability(
      visible: true,
      enabled: context.isOnline,
      subtitle: context.isOnline ? null : context.paymentStrings.unavailableOffline,
    );
  }
}
