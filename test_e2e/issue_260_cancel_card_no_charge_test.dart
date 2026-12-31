import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/features/payment_execution/presentation/screens/edc_card_execution_screen.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';

import 'e2e_helpers.dart';

Future<int> _startCardPayment(WidgetTester tester) async {
  await pumpUntilFound(tester, find.byType(ProductTile));
  await tapVisible(tester, find.byType(ProductTile).first);
  await ensureCartPanelVisible(tester);
  await tapVisible(tester, find.byKey(const ValueKey<String>('cart-charge-btn')));
  await pumpUntilFound(tester, find.byKey(const ValueKey<String>('tender-option-rail_edc_card')));
  await tester.tap(find.byKey(const ValueKey<String>('tender-option-rail_edc_card')));
  await pumpUntilFound(tester, find.byType(EdcCardExecutionScreen));
  return waitForCardRequest(tester);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Cancelling a card payment stops the terminal and charges nothing', (tester) async {
    await resetSimulator(cardBalanceMinor: 0);
    await launchAndOpenShift(tester);
    await resetSimulator(cardBalanceMinor: 5000000);
    final openingBalanceMinor = await readCardBalanceMinor();
    final database = GetIt.instance<PosDatabase>();
    final before = await readCardTerminal();

    await _startCardPayment(tester);
    await reviewPause('Card terminal is waiting for a card');
    await tester.tap(find.byKey(const ValueKey<String>('edc-cancel-btn')));
    await pumpUntilFound(tester, find.byType(RegisterScreen));
    await reviewPause('Payment cancelled, back at the register');

    expect(
      (await readCardTerminal())['activeSale'],
      isNull,
      reason: 'The terminal must stop waiting for a card',
    );
    await tapCard();
    await tester.pump(const Duration(seconds: 1));
    await reviewPause('Customer tapped the card after the cancel');
    final after = await readCardTerminal();
    expect(after['transactionCount'], before['transactionCount'], reason: 'No new charge');
    expect(after['totalMinor'], before['totalMinor']);
    expect(await readCardBalanceMinor(), openingBalanceMinor);
    final cancelled = await database.select(database.orders).getSingle();
    expect(cancelled.status, OrderStatus.cancelled);

    final amountMinor = await _startCardPayment(tester);
    await tapCard();
    await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
    await reviewPause('A new card payment works');
    expect(await readCardBalanceMinor(), openingBalanceMinor - amountMinor);
    final orders = await database.select(database.orders).get();
    expect(orders, hasLength(2));
    final order = orders.singleWhere((candidate) => candidate.id != cancelled.id);
    expect(order.status, OrderStatus.paid);
    expect(order.totalMinor, amountMinor);
  });
}
