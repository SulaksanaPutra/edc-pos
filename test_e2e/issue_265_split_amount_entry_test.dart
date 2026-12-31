import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_leg_card.dart';

import 'e2e_helpers.dart';

String _amount(WidgetTester tester) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('split-composer-amount')),
        matching: find.byType(EditableText),
      ),
    )
    .controller
    .text;

int _remaining(WidgetTester tester) => tester
    .widget<PosCurrencyText>(find.byKey(const ValueKey<String>('split-remaining-amount')))
    .amountMinor;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Typing a split amount replaces the pre-filled one and cannot exceed the bill', (
    tester,
  ) async {
    requireStore('default');
    await turnScreen(tester, kTabletLandscape);
    await launchAndOpenShift(tester);
    await addProducts(tester);
    await tapKey(tester, 'cart-split-payment-btn');
    await pumpUntilFound(tester, find.byKey(const ValueKey<String>('split-composer-amount')));
    expect(_amount(tester), '14.07');

    await tapKey(tester, 'keypad-digit-5');
    await tapKey(tester, 'keypad-double-zero');
    await reviewPause('Typed 5 then 00');
    expect(_amount(tester), '5.00');
    await tapKey(tester, 'split-add-btn');
    expect(find.byType(SplitLegCard), findsOneWidget);
    expect(_remaining(tester), 905);

    await tapKey(tester, 'keypad-digit-2');
    await tapKey(tester, 'keypad-double-zero');
    await tapKey(tester, 'keypad-digit-0');
    expect(_amount(tester), '20.00');
    await tapKey(tester, 'split-add-btn');
    await reviewPause('Tried to add more than the remaining balance');
    expect(find.byType(SplitLegCard), findsOneWidget, reason: 'The larger payment is refused');
    expect(_remaining(tester), 905);
    expect(find.byKey(const ValueKey<String>('split-amount-too-high')), findsOneWidget);
  });
}
