import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/core/copy/payment_method_labels.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';

import 'e2e_helpers.dart';

const int _firstAmountMinor = 500;

final Finder _qrCode = find.byKey(const ValueKey<String>('qris-dynamic-qr-canvas'));

Future<void> _startSplit(WidgetTester tester, {required bool isQrFirst}) async {
  await addProducts(tester);
  await ensureCartPanelVisible(tester);
  await tapVisible(tester, find.byKey(const ValueKey<String>('cart-split-payment-btn')));
  final modal = find.byType(SplitTenderOrchestratorModal);
  await pumpUntilFound(tester, modal);
  final common = tester.element(modal).strings.common;
  final qrLabel = common.tender(TenderType.qris);
  if (isQrFirst) {
    await selectSplitMethod(tester, from: TenderType.cash, to: TenderType.qris, label: qrLabel);
    await addCashPayment(tester, _firstAmountMinor);
    await addRemaining(
      tester,
      from: TenderType.qris,
      to: TenderType.cash,
      label: common.tender(TenderType.cash),
    );
  } else {
    await addCashPayment(tester, _firstAmountMinor);
    await addRemaining(tester, from: TenderType.cash, to: TenderType.qris, label: qrLabel);
  }
  final payButton = find.byKey(const ValueKey<String>('split-lock-and-pay-btn'));
  await tester.ensureVisible(payButton);
  await settle(tester);
  await tester.tap(payButton);
  await pumpUntilFound(tester, _qrCode);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('A split payment shows its QR and waits until the customer pays', (tester) async {
    requireStore('default');
    await resetSimulator(cardBalanceMinor: 10000);
    await launchAndOpenShift(tester);
    final database = GetIt.instance<PosDatabase>();

    for (final (index, isQrFirst) in const <bool>[false, true].indexed) {
      await _startSplit(tester, isQrFirst: isQrFirst);
      await reviewPause('QR shown for the customer');
      expect(find.byType(ReceiptConfirmedScreen), findsNothing);
      await payQris(tester);
      await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      await reviewPause('Split payment confirmed');
      final orders = await database.select(database.orders).get();
      expect(orders, hasLength(index + 1));
      expect(orders.map((order) => order.status), everyElement(OrderStatus.paid));
      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));
      await pumpUntilFound(tester, find.byType(ProductTile));
    }

    await _startSplit(tester, isQrFirst: false);
    await tapVisible(tester, find.byKey(const ValueKey<String>('qris-cancel-btn')));
    final back = find.byKey(const ValueKey<String>('split-saga-cancel-btn'));
    await pumpUntilFound(tester, back);
    await reviewPause('QR cancelled');
    expect(await tryToPayLatestCode(), isNot('PAID'), reason: 'A cancelled QR cannot be paid');
    await tapVisible(tester, back);
    await pumpUntilFound(tester, find.byType(RegisterScreen));
    final legs = await database.select(database.paymentLegs).get();
    expect(legs.where((leg) => leg.fsmState == PaymentLegState.failed), hasLength(1));
    final orders = await database.select(database.orders).get();
    expect(orders.where((order) => order.status == OrderStatus.cancelled), hasLength(1));
  });
}
