import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/core/copy/payment_method_labels.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';

import 'e2e_helpers.dart';

const int _openingCardBalanceMinor = 10000;

const int _cashMinor = 500;

const int _cardMinor = 905;

final Finder _errorBanner = find.byKey(const ValueKey<String>('split-saga-error-banner'));

final Finder _retryButton = find.byKey(const ValueKey<String>('split-saga-retry-btn'));

final Finder _backButton = find.byKey(const ValueKey<String>('split-saga-cancel-btn'));

Future<void> _startSplitPayment(WidgetTester tester) async {
  await addProducts(tester);
  await ensureCartPanelVisible(tester);
  await tapVisible(tester, find.byKey(const ValueKey<String>('cart-split-payment-btn')));
  final modal = find.byType(SplitTenderOrchestratorModal);
  await pumpUntilFound(tester, modal);
  final cardLabel = tester.element(modal).strings.common.tender(TenderType.edcCard);
  await addSplitAmount(tester, _cashMinor);
  await addRemainingOnCard(tester, cardLabel);
  final payButton = find.byKey(const ValueKey<String>('split-lock-and-pay-btn'));
  await tester.ensureVisible(payButton);
  await settle(tester);
  await tester.tap(payButton);
}

Future<void> _expectNotice(WidgetTester tester, Notice notice) async {
  await pumpUntilFound(tester, _errorBanner);
  await settle(tester);
  final text = tester.element(_errorBanner).strings.notices.text(notice);
  expect(find.descendant(of: _errorBanner, matching: find.text(text)), findsOneWidget);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('A split payment that cannot finish tells the cashier what was charged', (
    tester,
  ) async {
    requireStore('default');
    await resetSimulator(cardBalanceMinor: _openingCardBalanceMinor);
    await launchAndOpenShift(tester);
    final database = GetIt.instance<PosDatabase>();

    await database.customStatement(
      'CREATE TRIGGER block_order_save BEFORE UPDATE ON orders '
      "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
    );
    await _startSplitPayment(tester);
    await tapCardOnTerminal(tester, amountMinor: _cardMinor);
    await _expectNotice(tester, const Notice(NoticeCode.splitSaveFailed));
    await reviewPause('Order could not be saved after the charge');
    expect(await readCardBalanceMinor(), _openingCardBalanceMinor - _cardMinor);

    await database.customStatement('DROP TRIGGER block_order_save');
    await tapVisible(tester, _retryButton);
    await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
    await reviewPause('Order saved on the second try');
    expect(
      await readCardBalanceMinor(),
      _openingCardBalanceMinor - _cardMinor,
      reason: 'Saving again must not charge again',
    );
    final saved = await database.select(database.orders).getSingle();
    expect(saved.status, OrderStatus.paid);
    await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));
    await pumpUntilFound(tester, find.byType(ProductTile));

    await _startSplitPayment(tester);
    await disconnectCardTerminal(tester);
    await _expectNotice(tester, const Notice(NoticeCode.splitPaymentUnconfirmed, count: 2));
    await reviewPause('Card terminal dropped out during the payment');
    expect(_retryButton, findsNothing);
    final legs = await database.select(database.paymentLegs).get();
    expect(legs.where((leg) => leg.fsmState == PaymentLegState.unknownTimeout), hasLength(1));
    await tapVisible(tester, _backButton);
    await pumpUntilFound(tester, find.byType(RegisterScreen));
  });
}
