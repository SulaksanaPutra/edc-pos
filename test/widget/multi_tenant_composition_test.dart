import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/capabilities/contracts/payment_rail_capability.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/payment_execution/application/payment_method_policy.dart';
import 'package:pos/features/payment_execution/capabilities/cash_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/edc_card_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/qris_rail_capability.dart';
import 'package:pos/features/payment_execution/presentation/widgets/choose_payment_method_modal.dart';
import 'package:pos/tenants/default/default_profile.dart';
import 'package:pos/tenants/lumina/lumina_profile.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  testWidgets('PosPrimaryButton renders the active tenant primary color', (tester) async {
    PosTokenResolver.activate(LuminaProfile.profile.tokens);
    addTearDown(() => PosTokenResolver.activate(PosTokenResolver.defaults));
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.build(copy: LuminaProfile.profile.copy.english),
        home: Scaffold(
          body: PosPrimaryButton(
            label: LuminaProfile.profile.copy.english.chargeLabel,
            onPressed: () {},
          ),
        ),
      ),
    );

    final material = tester.widget<Material>(
      find.descendant(of: find.byType(PosPrimaryButton), matching: find.byType(Material)),
    );
    expect(material.color, LuminaProfile.profile.tokens.palette.primary);
    expect(material.color, isNot(DefaultProfile.profile.tokens.palette.primary));
    expect(find.text('Settle Ticket'), findsOneWidget);
  });

  testWidgets('ChoosePaymentMethodModal renders only enabled tenant payment rails', (tester) async {
    PosTokenResolver.activate(LuminaProfile.profile.tokens);
    addTearDown(() => PosTokenResolver.activate(PosTokenResolver.defaults));
    final clock = FakeDualClock();
    const rails = <PaymentRailCapability>[QrisRailCapability(), EdcCardRailCapability()];

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.build(copy: LuminaProfile.profile.copy.english),
        home: Scaffold(
          body: ChoosePaymentMethodModal(
            orderNumber: 'ORD-101',
            totalDueMinor: 50000,
            cashRoundingDeltaMinor: 0,
            dualClock: clock,
            paymentRails: rails,
            policy: const PaymentMethodPolicy(
              accessMode: AccessMode.selfCheckout,
              allowCash: false,
              allowSplitPayment: false,
              showOrderNumberCaption: true,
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
