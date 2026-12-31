import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/features/payment_execution/presentation/screens/dynamic_qris_execution_screen.dart';
import 'package:pos/features/payment_execution/presentation/screens/edc_card_execution_screen.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';

import 'e2e_helpers.dart';

const Map<String, int> _basket = <String, int>{'Gel Manicure': 1, 'Argan Hair Serum 50ml': 1};

const int _totalMinor = 566100;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Cancelling a payment keeps the basket', (tester) async {
    requireStore('lumina');
    await launchAsGuest(tester, screen: kTabletLandscape);
    await resetSimulator(cardBalanceMinor: 1000000);
    for (final name in _basket.keys) {
      await addProduct(tester, name);
    }
    expect(readCartTotalMinor(tester), _totalMinor);

    await choosePaymentMethod(tester, 'rail_qris');
    await pumpUntilFound(tester, find.byType(DynamicQrisExecutionScreen));
    await reviewPause('QRIS payment started');
    await tapKey(tester, 'qris-cancel-btn');
    await pumpUntilFound(tester, find.byType(RegisterScreen));
    await settle(tester);
    await reviewPause('QRIS payment cancelled');
    expect(await tryToPayLatestCode(), 'REVERSED', reason: 'The bank must refuse the old code');
    expect(readCartLines(tester), _basket, reason: 'Basket after cancelling QRIS');
    expect(readCartTotalMinor(tester), _totalMinor);

    await choosePaymentMethod(tester, 'rail_edc_card');
    await pumpUntilFound(tester, find.byType(EdcCardExecutionScreen));
    await waitForCardRequest(tester);
    await reviewPause('Card payment started');
    await tapKey(tester, 'edc-cancel-btn');
    await pumpUntilFound(tester, find.byType(RegisterScreen));
    await settle(tester);
    await reviewPause('Card payment cancelled');
    expect(readCartLines(tester), _basket, reason: 'Basket after cancelling the card payment');
    expect(readCartTotalMinor(tester), _totalMinor);

    await choosePaymentMethod(tester, 'rail_edc_card');
    await tapCardOnTerminal(tester, amountMinor: _totalMinor);
    await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
    await tapKey(tester, 'receipt-start-new-sale-btn');
    await pumpUntilFound(tester, find.byType(RegisterScreen));
    await settle(tester);
    expect(readCartLines(tester), isEmpty, reason: 'Basket after a successful payment');
    await reviewPause('Paid, and the next guest starts with an empty basket');
  });
}
