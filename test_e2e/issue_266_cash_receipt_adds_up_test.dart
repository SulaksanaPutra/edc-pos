import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';

import 'e2e_helpers.dart';

int? _printedCents(List<String> receipt, String label) {
  for (final line in receipt) {
    final parts = line.split(' | ');
    if (parts.length == 2 && parts.first.startsWith(label)) {
      final digits = int.parse(parts.last.replaceAll(RegExp(r'\D'), ''));
      return parts.last.contains('-') ? -digits : digits;
    }
  }
  return null;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('A cash receipt adds up and shows the change', (tester) async {
    requireStore('default');
    await turnScreen(tester, kTabletLandscape);
    await launchAndOpenShift(tester);
    await resetSimulator(cardBalanceMinor: 0);
    await addProduct(tester, 'Cold Brew Tonic');
    await choosePaymentMethod(tester, 'rail_cash');
    await tapVisible(tester, find.text(r'$10.00'));
    await reviewPause(r'Cash screen with $10.00 received');
    await tapKey(tester, 'cash-complete-btn');
    await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
    await tester.pump(const Duration(seconds: 1));
    await reviewPause('Cash payment confirmed');

    final receipt = await readLastPrintedReceipt();
    debugPrint('[E2E] Receipt:\n${receipt.join('\n')}');
    final subtotal = _printedCents(receipt, 'Subtotal')!;
    final tax = _printedCents(receipt, 'Sales tax')!;
    final rounding = _printedCents(receipt, 'Rounding') ?? 0;
    expect(_printedCents(receipt, 'TOTAL'), 515);
    expect(subtotal + tax + rounding, 515, reason: 'The printed lines add up to the total');
    expect(rounding, 1);
    expect(_printedCents(receipt, 'Cash received'), 1000);
    expect(_printedCents(receipt, 'Change'), 485);
    expect(
      find.byKey(const ValueKey<String>('receipt-change-due')),
      findsOneWidget,
      reason: 'The cashier can check the change after paying',
    );
  });
}
