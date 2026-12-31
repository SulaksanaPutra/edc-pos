import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/core/ui/primitives/pos_qr_canvas.dart';
import 'package:pos/features/payment_execution/presentation/screens/cash_tender_calculator_screen.dart';
import 'package:pos/features/payment_execution/presentation/screens/dynamic_qris_execution_screen.dart';
import 'package:pos/features/payment_execution/presentation/screens/edc_card_execution_screen.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';

import 'e2e_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Payment methods checkout: Cash, Dynamic QRIS, EDC Card (EMV/NFC), and Split Tender',
    (tester) async {
      await launchAndOpenShift(tester);

      await tester.tap(find.byType(ProductTile).first);
      await tester.pumpAndSettle();

      await ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
      await tester.pumpAndSettle();

      await pumpUntilFound(tester, find.byKey(const ValueKey<String>('tender-option-rail_cash')));
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-rail_cash')));
      await tester.pumpAndSettle();

      await pumpUntilFound(tester, find.byType(CashTenderCalculatorScreen));
      await tapVisible(tester, find.byKey(const ValueKey<String>('cash-quick-chip-0')));
      await tapVisible(tester, find.byKey(const ValueKey<String>('cash-complete-btn')));

      await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      expect(find.byKey(const ValueKey<String>('receipt-confirmed-hero')), findsOneWidget);
      await reviewPause('Screen 04A: Cash Payment Confirmed');

      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));

      await pumpUntilFound(tester, find.byType(RegisterScreen));
      await pumpUntilFound(tester, find.byType(ProductTile));
      await tester.tap(find.byType(ProductTile).first);
      await tester.pumpAndSettle();

      await ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
      await tester.pumpAndSettle();

      await pumpUntilFound(tester, find.byKey(const ValueKey<String>('tender-option-rail_qris')));
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-rail_qris')));
      await tester.pumpAndSettle();

      await pumpUntilFound(tester, find.byType(DynamicQrisExecutionScreen));
      await pumpUntilFound(tester, find.byType(PosQrCanvas));
      await reviewPause('Screen 03B: Dynamic QRIS / E-Wallet Canvas rendered from gateway');

      if (kBffBaseUrl.isNotEmpty) {
        final intentFinder = find.byKey(const ValueKey<String>('qris-intent-id-text'));
        if (intentFinder.evaluate().isNotEmpty) {
          final intentText = (tester.widget<Text>(intentFinder).data ?? '').replaceFirst(
            'Intent: ',
            '',
          );
          if (intentText.isNotEmpty) {
            final dio = Dio()..options.baseUrl = kBffBaseUrl;
            await dio.post<Object?>(
              '/v1/mock/payments/${Uri.encodeComponent(intentText)}/trigger',
              data: <String, Object?>{'state': 'PAID'},
            );
          }
        }
      }

      await tapVisible(tester, find.byKey(const ValueKey<String>('qris-check-status-btn')));

      await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      expect(find.textContaining('QRIS'), findsOneWidget);
      await reviewPause('Screen 04A: QRIS Payment Confirmed');

      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));

      await pumpUntilFound(tester, find.byType(RegisterScreen));
      await pumpUntilFound(tester, find.byType(ProductTile));
      await tester.tap(find.byType(ProductTile).first);
      await tester.pumpAndSettle();

      await ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
      await tester.pumpAndSettle();

      await pumpUntilFound(
        tester,
        find.byKey(const ValueKey<String>('tender-option-rail_edc_card')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-rail_edc_card')));
      await tester.pump();

      await pumpUntilFound(tester, find.byType(EdcCardExecutionScreen));
      await reviewPause('Screen 03A: EDC Card EMV/NFC Hardware Simulator Streaming');

      await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      expect(find.textContaining('EDC Card'), findsOneWidget);
      await reviewPause('Screen 04A: EDC Card Payment Confirmed');

      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));

      await pumpUntilFound(tester, find.byType(RegisterScreen));
      await pumpUntilFound(tester, find.byType(ProductTile));
      await tester.tap(find.byType(ProductTile).first);
      await tester.pumpAndSettle();

      await ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-split-payment-btn')));
      await tester.pumpAndSettle();

      await pumpUntilFound(tester, find.byType(SplitTenderOrchestratorModal));
      await reviewPause('Screen 02B: Split-Tender Orchestrator');

      await tester.tap(find.byKey(const ValueKey<String>('add-tender-cash')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('add-tender-edc')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('split-evenly-btn')));
      await tester.pumpAndSettle();
      await reviewPause('Allocated split evenly across Cash + EDC Card');

      await tester.ensureVisible(find.byKey(const ValueKey<String>('split-lock-and-pay-btn')));
      await tester.tap(find.byKey(const ValueKey<String>('split-lock-and-pay-btn')));
      await tester.pumpAndSettle();

      await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      expect(find.textContaining('Split Tender'), findsOneWidget);
      await reviewPause('Screen 04A: Split Payment Confirmed');

      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));
    },
  );
}
