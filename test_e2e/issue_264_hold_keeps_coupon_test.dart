import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/features/register/presentation/widgets/held_orders_drawer.dart';

import 'e2e_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('A held order keeps its coupon and total', (tester) async {
    requireStore('default');
    await turnScreen(tester, kTabletLandscape);
    await launchAndOpenShift(tester);
    await addProducts(tester);
    await applyCoupon(tester, 'SAVE1');
    expect(readCartTotalMinor(tester), 1299);
    await reviewPause('SAVE1 applied');

    await tapKey(tester, 'cart-hold-order-btn');
    await tapKey(tester, 'hold-order-confirm-btn');
    await reviewPause('Order on hold');
    expect(readCartLines(tester), isEmpty);

    await resumeFirstHeldOrder(tester);
    await reviewPause('Order resumed');
    expect(readCartLines(tester), <String, int>{'Oat Latte': 1, 'Kintamani Natural 250g': 1});
    expect(readCartTotalMinor(tester), 1299, reason: 'The customer pays the held total');
    expect(find.byKey(const ValueKey<String>('cart-coupon-applied-card')), findsOneWidget);
    expect(find.textContaining('SAVE1'), findsWidgets);
    expect(find.byType(HeldOrdersDrawer), findsNothing, reason: 'The panel closes');
  });
}
