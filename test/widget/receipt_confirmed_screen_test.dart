import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/features/receipt_offline/application/receipt_print_formatter.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/receipt_confirmed_screen.dart';

void main() {
  test('ReceiptPrintFormatter injects DUPLICATE header when WAL printCount >= 1', () {
    final original = ReceiptPrintFormatter.formatReceiptLines(
      orderId: '20261201001',
      amountMinor: 111000,
      railLabel: 'EDC Card',
      printCountBeforeIncrement: 0,
    );
    expect(original.contains(ReceiptPrintFormatter.duplicateHeader), isFalse);

    final reprint = ReceiptPrintFormatter.formatReceiptLines(
      orderId: '20261201001',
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
            theme: PosTheme.light,
            home: Scaffold(
              body: ReceiptConfirmedScreen(
                orderId: '202612011042',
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

        // Plain copy checks (no jargon)
        expect(find.text('Thermal Printer'), findsNothing);
        expect(find.text('Reprint Duplicate Receipt'), findsNothing);
        expect(find.textContaining('DUPLICATE header'), findsNothing);
        expect(find.textContaining('time(s)'), findsNothing);
        expect(find.text('Receipt'), findsNothing);
        expect(find.text('Printed once.'), findsNothing);
        expect(find.text('Reprint Receipt'), findsOneWidget);

        // Harmonized hero card + successSoft badge
        final heroBox = tester.widget<DecoratedBox>(
          find.byKey(const ValueKey<String>('receipt-confirmed-hero')),
        );
        final heroDecoration = heroBox.decoration as BoxDecoration;
        expect(heroDecoration.color, PosColors.successContainer);
        final badge = tester.widget<IconBadge>(find.byType(IconBadge));
        expect(badge.tone, IconBadgeTone.successSoft);
        expect(find.text('Payment Confirmed'), findsOneWidget);
        expect(find.text('Order #202612011042'), findsOneWidget);
        expect(find.text('QRIS'), findsNothing);

        // Single centered vertical layout across both viewports
        final heroRect = tester.getRect(
          find.byKey(const ValueKey<String>('receipt-confirmed-hero')),
        );
        final printBtnRect = tester.getRect(
          find.byKey(const ValueKey<String>('receipt-print-btn')),
        );
        final waBtn = find.byKey(const ValueKey<String>('receipt-dispatch-whatsapp'));
        final smsBtn = find.byKey(const ValueKey<String>('receipt-dispatch-sms'));
        final emailBtn = find.byKey(const ValueKey<String>('receipt-dispatch-email'));
        final waRect = tester.getRect(waBtn);
        final smsRect = tester.getRect(smsBtn);
        final emailRect = tester.getRect(emailBtn);
        final newSaleBtn = find.byKey(const ValueKey<String>('receipt-start-new-sale-btn'));
        final newSaleRect = tester.getRect(newSaleBtn);

        expect(waRect.top, greaterThanOrEqualTo(heroRect.bottom));
        expect(newSaleRect.top, greaterThanOrEqualTo(waRect.bottom));
        expect(printBtnRect.top, greaterThanOrEqualTo(newSaleRect.bottom));

        // Evenly spaced single-row digital receipt buttons
        expect(waRect.center.dy, closeTo(smsRect.center.dy, 0.5));
        expect(smsRect.center.dy, closeTo(emailRect.center.dy, 0.5));
        expect(waRect.width, closeTo(smsRect.width, 1.0));
        expect(smsRect.width, closeTo(emailRect.width, 1.0));

        await tester.ensureVisible(waBtn);
        await tester.pumpAndSettle();
        await tester.tap(waBtn);
        await tester.pumpAndSettle();
        expect(dispatchedChannel, 'WhatsApp');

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

  testWidgets('ReceiptConfirmedScreen formats printCount 0 and >1 without jargon', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PosTheme.light,
        home: Scaffold(
          body: ReceiptConfirmedScreen(
            orderId: '202612012001',
            amountMinor: 50000,
            railLabel: 'Cash',
            printCount: 0,
            onPrintReceipt: () {},
            onStartNewSale: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Not printed yet.'), findsNothing);
    expect(find.text('Print Receipt'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: PosTheme.light,
        home: Scaffold(
          body: ReceiptConfirmedScreen(
            orderId: '202612012001',
            amountMinor: 50000,
            railLabel: 'Cash',
            printCount: 3,
            onPrintReceipt: () {},
            onStartNewSale: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Printed 3 times.'), findsNothing);
    expect(find.text('Reprint Receipt'), findsOneWidget);
    expect(find.textContaining('time(s)'), findsNothing);
    expect(find.textContaining('DUPLICATE header'), findsNothing);
  });

  testWidgets('ReceiptConfirmedScreen self-checkout uses concise copy', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PosTheme.light,
        home: Scaffold(
          body: ReceiptConfirmedScreen(
            orderId: '20261229003',
            amountMinor: 195360,
            railLabel: 'QRIS',
            printCount: 1,
            isSelfCheckout: true,
            onPrintReceipt: () {},
            onStartNewSale: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Payment Confirmed'), findsOneWidget);
    expect(find.text('Order #20261229003'), findsOneWidget);
    expect(find.text('Start New Order'), findsOneWidget);
    expect(find.textContaining('Thank You!'), findsNothing);
    expect(find.text('Done · Start Next Order'), findsNothing);
  });
}
