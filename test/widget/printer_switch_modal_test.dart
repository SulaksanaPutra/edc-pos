import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/printer_device_info.dart';
import 'package:aegistill_mpos/features/receipt_offline/presentation/widgets/printer_switch_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders PrinterSwitchModal, switches fallback printer, and passes WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        String? selectedPrinterId;
        await tester.pumpWidget(
          MaterialApp(
            theme: AegisTheme.light,
            home: Scaffold(
              body: Center(
                child: PrinterSwitchModal(
                  printers: const <PrinterDeviceInfo>[
                    PrinterDeviceInfo(
                      id: 'bt-1',
                      name: 'Countertop EPSON TM-T82',
                      isConnected: true,
                      hasPaper: false,
                      isActive: true,
                    ),
                    PrinterDeviceInfo(
                      id: 'bt-2',
                      name: 'Backup Star TSP100',
                      isConnected: true,
                      hasPaper: true,
                    ),
                  ],
                  onSelectAndReprint: (id) => selectedPrinterId = id,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final selectBackup = find.byKey(const ValueKey<String>('printer-select-bt-2'));
        await tester.ensureVisible(selectBackup);
        await tester.pumpAndSettle();
        await tester.tap(selectBackup);
        await tester.pumpAndSettle();
        expect(selectedPrinterId, 'bt-2');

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
