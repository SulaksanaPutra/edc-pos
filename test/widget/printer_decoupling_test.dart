import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/features/receipt_offline/application/printer_fault_code.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/printer_fault_recovery_card.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  for (final fault in const <PrinterFaultCode>[
    PrinterFaultCode.paperOut,
    PrinterFaultCode.lidOpen,
    PrinterFaultCode.bluetoothTimeout,
  ]) {
    testWidgets('UI-04: Start New Sale remains enabled on ${fault.name}', (tester) async {
      var startedNewSale = false;

      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: Scaffold(
            body: PrinterFaultRecoveryCard(
              faultCode: fault,
              onRetryPrint: () {},
              onSwitchPrinter: () {},
              onQueueForLater: () {},
              onStartNewSale: () => startedNewSale = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final startBtn = find.byKey(const ValueKey<String>('printer-fault-start-new-sale-btn'));
      expect(startBtn, findsOneWidget);
      await tester.ensureVisible(startBtn);
      await tester.pumpAndSettle();
      await tester.tap(startBtn);
      await tester.pumpAndSettle();

      expect(startedNewSale, isTrue);
    });
  }
}
