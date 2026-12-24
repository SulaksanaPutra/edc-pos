import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/receipt_print_formatter.dart';
import 'package:aegistill_mpos/features/receipt_offline/presentation/widgets/receipt_confirmed_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ReceiptPrintFormatter injects DUPLICATE header when WAL printCount >= 1', () {
    final original = ReceiptPrintFormatter.formatReceiptLines(
      orderId: 'ORD-001',
      amountMinor: 111000,
      railLabel: 'EDC Card',
      printCountBeforeIncrement: 0,
    );
    expect(original.contains(ReceiptPrintFormatter.duplicateHeader), isFalse);

    final reprint = ReceiptPrintFormatter.formatReceiptLines(
      orderId: 'ORD-001',
      amountMinor: 111000,
      railLabel: 'EDC Card',
      printCountBeforeIncrement: 1,
    );
    expect(reprint.first, ReceiptPrintFormatter.duplicateHeader);
  });

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders 04A ReceiptConfirmedScreen, dispatch actions, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        String? dispatchedChannel;
        var startedNewSale = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AegisTheme.light,
            home: Scaffold(
              body: ReceiptConfirmedScreen(
                orderId: 'ORD-1042',
                amountMinor: 111000,
                railLabel: 'QRIS',
                printCount: 1,
                onPrintReceipt: () {},
                onSendDigitalReceipt: (channel) => dispatchedChannel = channel,
                onStartNewSale: () => startedNewSale = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final waBtn = find.byKey(const ValueKey<String>('receipt-dispatch-whatsapp'));
        await tester.ensureVisible(waBtn);
        await tester.pumpAndSettle();
        await tester.tap(waBtn);
        await tester.pumpAndSettle();
        expect(dispatchedChannel, 'WhatsApp');

        final newSaleBtn = find.byKey(const ValueKey<String>('receipt-start-new-sale-btn'));
        await tester.ensureVisible(newSaleBtn);
        await tester.pumpAndSettle();
        await tester.tap(newSaleBtn);
        await tester.pumpAndSettle();
        expect(startedNewSale, isTrue);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
