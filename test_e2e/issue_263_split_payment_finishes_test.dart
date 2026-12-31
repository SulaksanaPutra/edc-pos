import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/core/copy/payment_method_labels.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';

import 'e2e_helpers.dart';

typedef SplitCase = ({int cashMinor, int cardMinor});

const List<String> _products = <String>['Kintamani Natural 250g', 'Oat Latte'];

const int _openingCardBalanceMinor = 10000;

const List<SplitCase> _cases = <SplitCase>[
  (cashMinor: 500, cardMinor: 905),
  (cashMinor: 1000, cardMinor: 405),
];

String _dollars(int minor) => '\$${(minor / 100).toStringAsFixed(2)}';

Future<void> _addProducts(WidgetTester tester) async {
  final catalog = find
      .ancestor(of: find.byType(ProductTile).first, matching: find.byType(Scrollable))
      .first;
  for (final name in _products) {
    final tile = find.byWidgetPredicate(
      (widget) => widget is ProductTile && widget.item.name == name,
    );
    await tester.scrollUntilVisible(tile, 200, scrollable: catalog);
    await tapVisible(tester, tile);
  }
}

Future<void> _enterCash(WidgetTester tester, int amountMinor) async {
  final backspace = find.byKey(const ValueKey<String>('keypad-backspace'));
  for (var i = 0; i < 6; i++) {
    await tapVisible(tester, backspace);
  }
  for (final digit in amountMinor.toString().split('')) {
    await tapVisible(tester, find.byKey(ValueKey<String>('keypad-digit-$digit')));
  }
  await tapVisible(tester, find.byKey(const ValueKey<String>('split-add-btn')));
}

Future<void> _addRemainingOnCard(WidgetTester tester, String cardLabel) async {
  await tapVisible(tester, find.byKey(const ValueKey<String>('split-method-select-cash')));
  await tapVisible(tester, find.text(cardLabel).last);
  await pumpUntilFound(tester, find.byKey(const ValueKey<String>('split-method-select-edcCard')));
  await tapVisible(tester, find.byKey(const ValueKey<String>('split-add-btn')));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('A cash and card split payment finishes and saves the order once as paid', (
    tester,
  ) async {
    await resetSimulator(cardBalanceMinor: _openingCardBalanceMinor);
    await launchAndOpenShift(tester);
    final database = GetIt.instance<PosDatabase>();
    var expectedBalanceMinor = _openingCardBalanceMinor;

    for (final (index, split) in _cases.indexed) {
      final totalMinor = split.cashMinor + split.cardMinor;
      await reviewPause(
        'Split ${_dollars(split.cashMinor)} cash + ${_dollars(split.cardMinor)} card',
      );

      await _addProducts(tester);
      await ensureCartPanelVisible(tester);
      await reviewPause('Products added to the order');
      await tapVisible(tester, find.byKey(const ValueKey<String>('cart-split-payment-btn')));
      final modal = find.byType(SplitTenderOrchestratorModal);
      await pumpUntilFound(tester, modal);
      final common = tester.element(modal).strings.common;
      final cashLabel = common.tender(TenderType.cash);
      final cardLabel = common.tender(TenderType.edcCard);

      await _enterCash(tester, split.cashMinor);
      await reviewPause('Cash payment added');
      await _addRemainingOnCard(tester, cardLabel);
      await reviewPause('Card payment added, ready to pay');
      final payButton = find.byKey(const ValueKey<String>('split-lock-and-pay-btn'));
      await tester.ensureVisible(payButton);
      await tester.pumpAndSettle();
      await tester.tap(payButton);
      await tapCardOnTerminal(tester, amountMinor: split.cardMinor);

      expectedBalanceMinor -= split.cardMinor;
      expect(await readCardBalanceMinor(), expectedBalanceMinor, reason: 'Card charged once');

      await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      await reviewPause('Split payment confirmed');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('receipt-confirmed-hero')),
          matching: find.byWidgetPredicate(
            (widget) => widget is PosCurrencyText && widget.amountMinor == totalMinor,
          ),
        ),
        findsOneWidget,
      );

      final orders = await database.select(database.orders).get();
      expect(orders, hasLength(index + 1), reason: 'Each sale is saved once');
      expect(orders.map((order) => order.status), everyElement(OrderStatus.paid));
      final order = orders.firstWhere(
        (candidate) => orders.every((o) => o.createdAtServerMs <= candidate.createdAtServerMs),
      );
      expect(order.totalMinor, totalMinor);
      final legs = await (database.select(
        database.paymentLegs,
      )..where((leg) => leg.orderId.equals(order.id))).get();
      expect(legs.map((leg) => leg.fsmState), everyElement(PaymentLegState.paid));
      expect(
        legs.map((leg) => (leg.tenderType, leg.amountMinor)),
        unorderedEquals(<(TenderType, int)>[
          (TenderType.cash, split.cashMinor),
          (TenderType.edcCard, split.cardMinor),
        ]),
      );

      await tester.pump(const Duration(seconds: 1));
      final receipt = await readLastPrintedReceipt();
      for (final (label, minor) in <(String, int)>[
        (cashLabel, split.cashMinor),
        (cardLabel, split.cardMinor),
      ]) {
        expect(
          receipt.any(
            (line) =>
                line.toLowerCase().contains(label.toLowerCase()) && line.contains(_dollars(minor)),
          ),
          isTrue,
          reason: 'Receipt must list $label ${_dollars(minor)}. Printed: $receipt',
        );
      }
      expect(receipt.any((line) => line.contains(_dollars(totalMinor))), isTrue);

      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));
      await pumpUntilFound(tester, find.byType(RegisterScreen));
      await pumpUntilFound(tester, find.byType(ProductTile));
    }
  });
}
