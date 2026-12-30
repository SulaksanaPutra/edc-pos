import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/capabilities/payment_rail_capability.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/features/payment_execution/application/cash_rail_capability.dart';
import 'package:pos/features/payment_execution/application/edc_card_rail_capability.dart';
import 'package:pos/features/payment_execution/application/payment_method_policy.dart';
import 'package:pos/features/payment_execution/application/qris_rail_capability.dart';
import 'package:pos/features/payment_execution/presentation/widgets/choose_payment_method_modal.dart';
import 'package:pos/tenants/retail_default/retail_default_profile.dart';
import 'package:pos/tenants/salon_booking/salon_booking_profile.dart';

void main() {
  testWidgets('PosPrimaryButton renders tenant PosPalette.primary color', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PosTheme.fromPalette(
          SalonBookingProfile.profile.palette,
          copy: SalonBookingProfile.profile.copy,
        ),
        home: Scaffold(
          body: PosPrimaryButton(
            label: SalonBookingProfile.profile.copy.chargeLabel,
            onPressed: () {},
          ),
        ),
      ),
    );

    final material = tester.widget<Material>(
      find.descendant(of: find.byType(PosPrimaryButton), matching: find.byType(Material)),
    );
    expect(material.color, SalonBookingProfile.profile.palette.primary);
    expect(material.color, isNot(RetailDefaultProfile.profile.palette.primary));
    expect(find.text('Settle Ticket'), findsOneWidget);
  });

  testWidgets('ChoosePaymentMethodModal renders only enabled tenant payment rails', (tester) async {
    final clock = FakeDualClock();
    const rails = <PaymentRailCapability>[QrisRailCapability(), EdcCardRailCapability()];

    await tester.pumpWidget(
      MaterialApp(
        theme: PosTheme.fromPalette(
          SalonBookingProfile.profile.palette,
          copy: SalonBookingProfile.profile.copy,
        ),
        home: Scaffold(
          body: ChoosePaymentMethodModal(
            orderNumber: 'ORD-101',
            totalDueMinor: 50000,
            cashRoundingDeltaMinor: 0,
            dualClock: clock,
            paymentRails: rails,
            policy: const PaymentMethodPolicy(
              allowCash: false,
              allowSplitPayment: false,
              showOrderNumberCaption: true,
              modalTitle: 'Settle Payment',
              edcCardTitle: 'Card',
              qrisTitle: 'QRIS',
            ),
            onTenderSelected: (_) {},
            onOpenSplitPayment: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey<String>('tender-option-rail_qris')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('tender-option-rail_edc_card')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('tender-option-cash')), findsNothing);
    expect(find.byKey(const ValueKey<String>('tender-option-rail_cash')), findsNothing);
    expect(find.byKey(const ValueKey<String>('payment-method-split-btn')), findsNothing);

    const allCashIncluded = <PaymentRailCapability>[QrisRailCapability(), CashRailCapability()];
    expect(allCashIncluded.length, 2);
  });
}
