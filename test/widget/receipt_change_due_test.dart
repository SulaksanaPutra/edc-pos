import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  for (final (changeDueMinor, matcher) in <(int, Matcher)>[
    (485, findsOneWidget),
    (0, findsNothing),
  ]) {
    testWidgets('payment confirmed with $changeDueMinor change', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: usdMoneyBuilder,
          theme: PosTheme.light,
          home: Scaffold(
            body: ReceiptConfirmedScreen(
              orderId: '20261231001',
              amountMinor: 515,
              changeDueMinor: changeDueMinor,
              printCount: 0,
              onStartNewSale: () {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey<String>('receipt-change-due')), matcher);
      expect(find.text(r'$4.85'), matcher);
    });
  }
}
