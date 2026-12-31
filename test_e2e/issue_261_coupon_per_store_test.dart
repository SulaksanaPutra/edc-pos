import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'e2e_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('A store accepts only its own coupons', (tester) async {
    requireStore('lumina');
    await turnScreen(tester, kTabletLandscape);
    await launchAndOpenShift(tester);
    await addProduct(tester, 'Signature Haircut');
    expect(readCartTotalMinor(tester), 199800);

    for (final code in <String>['SAVE1', 'MEMBER10', 'WELCOME15', 'KOPI20']) {
      await applyCoupon(tester, code);
      await reviewPause('Tried $code from the other store');
      expect(
        find.text('Coupon code not found. Please check and try again.'),
        findsOneWidget,
        reason: '$code belongs to another store',
      );
      expect(readCartTotalMinor(tester), 199800);
    }

    await applyCoupon(tester, 'SPA20K');
    await reviewPause('SPA20K accepted');
    expect(find.byKey(const ValueKey<String>('cart-coupon-applied-card')), findsOneWidget);
    expect(readCartTotalMinor(tester), 177600);
  });
}
