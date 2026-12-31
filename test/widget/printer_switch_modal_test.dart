import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/features/receipt_offline/application/printer_device_info.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/printer_switch_modal.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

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
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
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
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  testWidgets('renders loading, empty, and error states with retry action', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: PrinterSwitchModal(
            printers: const <PrinterDeviceInfo>[],
            isLoading: true,
            onSelectAndReprint: (_) {},
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey<String>('printer-switch-loading')), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: PrinterSwitchModal(
            printers: const <PrinterDeviceInfo>[],
            onSelectAndReprint: (_) {},
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey<String>('printer-switch-empty')), findsOneWidget);
    expect(find.text('No printers configured'), findsOneWidget);

    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: PrinterSwitchModal(
            printers: const <PrinterDeviceInfo>[],
            errorMessage: 'Network timeout',
            onRetry: () => retried = true,
            onSelectAndReprint: (_) {},
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey<String>('printer-switch-error')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('printer-switch-retry-btn')));
    await tester.pumpAndSettle();
    expect(retried, isTrue);
  });
}
