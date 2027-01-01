import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/core/ui/primitives/pos_qr_canvas.dart';
import 'package:pos/features/payment_execution/presentation/screens/cash_tender_calculator_screen.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_leg_card.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/end_of_day_reconciliation_view.dart';

import 'e2e_helpers.dart';

const String _product = 'Oat Latte';

Future<void> _expectPaidWith(WidgetTester tester, String method) async {
  await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
  await tester.pump(const Duration(seconds: 1));
  expect((await readLastPrintedReceipt()).join('\n'), contains('PAID: $method'));
  await reviewPause('Paid with $method');
}

Future<void> _startNextSale(WidgetTester tester) async {
  await tapKey(tester, 'receipt-start-new-sale-btn');
  await pumpUntilFound(tester, find.byType(RegisterScreen));
  await addProduct(tester, _product);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Cash, QRIS, card, and split payments all reach a paid receipt', (tester) async {
    requireStore('default');
    await turnScreen(tester, kTabletLandscape);
    await launchAndOpenShift(tester);
    await resetSimulator(cardBalanceMinor: 100000);

    await addProduct(tester, _product);
    await choosePaymentMethod(tester, 'rail_cash');
    await pumpUntilFound(tester, find.byType(CashTenderCalculatorScreen));
    await tapKey(tester, 'cash-quick-chip-0');
    await tapKey(tester, 'cash-complete-btn');
    await _expectPaidWith(tester, 'CASH');

    await _startNextSale(tester);
    await choosePaymentMethod(tester, 'rail_qris');
    await pumpUntilFound(tester, find.byType(PosQrCanvas));
    await reviewPause('QRIS code on screen');
    await payQris(tester);
    await _expectPaidWith(tester, 'QRIS');

    await _startNextSale(tester);
    final cardTotalMinor = readCartTotalMinor(tester);
    await choosePaymentMethod(tester, 'rail_edc_card');
    await tapCardOnTerminal(tester, amountMinor: cardTotalMinor);
    await _expectPaidWith(tester, 'EDC CARD');

    await _startNextSale(tester);
    await tapKey(tester, 'cart-split-payment-btn');
    await pumpUntilFound(tester, find.byKey(const ValueKey<String>('split-composer-amount')));
    await addSplitAmount(tester, 200);
    await addRemainingOnCard(tester, 'EDC Card');
    expect(find.byType(SplitLegCard), findsNWidgets(2));
    final cardPartMinor = tester
        .widgetList<SplitLegCard>(find.byType(SplitLegCard))
        .last
        .leg
        .amountMinor;
    await tapKey(tester, 'split-lock-and-pay-btn');
    await tapCardOnTerminal(tester, amountMinor: cardPartMinor);
    await _expectPaidWith(tester, 'SPLIT TENDER');

    await tapKey(tester, 'receipt-start-new-sale-btn');
    await pumpUntilFound(tester, find.byType(RegisterScreen));
    await openEndOfDay(tester);
    final totals = tester
        .widget<EndOfDayReconciliationView>(find.byType(EndOfDayReconciliationView))
        .totals;
    expect(totals.cardSales.minor, cardTotalMinor + cardPartMinor);
    expect(totals.terminalCard, totals.cardSales);
    expect(totals.bankCard, totals.cardSales);
    expect(totals.digitalSales.isPositive, isTrue);
    await countExpectedCash(tester);
    await reviewPause('End of Day totals match after every payment method');
  });
}
