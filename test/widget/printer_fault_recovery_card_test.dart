import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/features/receipt_offline/application/printer_fault_code.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/printer_fault_recovery_card.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'keeps Start New Sale enabled during printer fault and fires recovery actions at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var retried = false;
        var switched = false;
        var queued = false;
        var startedNewSale = false;

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: PrinterFaultRecoveryCard(
                faultCode: PrinterFaultCode.paperOut,
                onRetryPrint: () => retried = true,
                onSwitchPrinter: () => switched = true,
                onQueueForLater: () => queued = true,
                onStartNewSale: () => startedNewSale = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('printer-fault-banner')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('printer-retry-btn')));
        await tester.tap(find.byKey(const ValueKey<String>('printer-switch-btn')));
        await tester.tap(find.byKey(const ValueKey<String>('printer-queue-later-btn')));
        final startBtn = find.byKey(const ValueKey<String>('printer-fault-start-new-sale-btn'));
        await tester.ensureVisible(startBtn);
        await tester.pumpAndSettle();
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        expect(retried, isTrue);
        expect(switched, isTrue);
        expect(queued, isTrue);
        expect(startedNewSale, isTrue);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
