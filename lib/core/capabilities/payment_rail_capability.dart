import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/payment_rail_availability.dart';
import 'package:pos/core/capabilities/payment_rail_context.dart';
import 'package:pos/domain/enums/tender_type.dart';

abstract interface class PaymentRailCapability {
  String get id;

  TenderType get tenderType;

  IconData get icon;

  String title(PaymentRailContext context);

  PaymentRailAvailability evaluateAvailability(PaymentRailContext context);
}
