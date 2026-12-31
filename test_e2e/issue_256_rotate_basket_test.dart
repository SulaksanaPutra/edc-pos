import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/features/payment_execution/presentation/widgets/choose_payment_method_modal.dart';
import 'package:pos/features/register/presentation/widgets/cart_panel.dart';

import 'e2e_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Turning to landscape closes the basket pop-up and keeps the basket', (tester) async {
    requireStore('lumina');
    await launchAsGuest(tester, screen: kTabletPortrait);
    await addProduct(tester, 'Signature Haircut');
    await tapKey(tester, 'pos-review-cart-btn');
    await pumpUntilFound(tester, find.byType(CartPanel));
    await reviewPause('Basket pop-up open in portrait');
    final lines = readCartLines(tester);
    expect(lines, <String, int>{'Signature Haircut': 1});
    expect(readCartTotalMinor(tester), 199800);

    await turnScreen(tester, kTabletLandscape);
    await reviewPause('Screen turned to landscape');

    expect(find.byType(CartPanel), findsOneWidget, reason: 'Only one basket on screen');
    expect(find.byType(BottomSheet), findsNothing, reason: 'The pop-up is closed');
    expect(readCartLines(tester), lines);
    expect(readCartTotalMinor(tester), 199800);

    await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
    await pumpUntilFound(tester, find.byType(ChoosePaymentMethodModal));
    await reviewPause('Pay button works in landscape');
  });
}
