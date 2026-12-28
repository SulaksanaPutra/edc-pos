import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/printer_fault_code.dart';
import 'package:aegistill_mpos/features/receipt_offline/presentation/widgets/printer_fault_recovery_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
          theme: AegisTheme.light,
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
