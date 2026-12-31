import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/copy/strings/boot_shift_strings_en.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_modal.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_snapshot.dart';
import 'package:pos/ports/receipt_printer_port.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  Future<void> pumpModalHost(
    WidgetTester tester, {
    required Size viewport,
    required ValueNotifier<TerminalIntegritySnapshot> integrity,
    required ValueNotifier<PeripheralHealthSnapshot> peripherals,
    VoidCallback? onRunQuickCheck,
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  TerminalHealthModal.show(
                    context: context,
                    integrityListenable: integrity,
                    peripheralsListenable: peripherals,
                    onRunQuickCheck: onRunQuickCheck,
                  );
                },
                child: const Text('Open Diagnostics'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Diagnostics'));
    await tester.pumpAndSettle();
  }

  group('TerminalHealthModal (01B)', () {
    for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
      testWidgets('renders nominal checks, peripherals, TTL, and passes a11y '
          'at ${viewport.width.toInt()}x${viewport.height.toInt()}', (tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          final integrity = ValueNotifier<TerminalIntegritySnapshot>(
            const TerminalIntegritySnapshot.nominal(),
          );
          final peripherals = ValueNotifier<PeripheralHealthSnapshot>(
            const PeripheralHealthSnapshot.nominal(),
          );
          addTearDown(integrity.dispose);
          addTearDown(peripherals.dispose);

          await pumpModalHost(
            tester,
            viewport: viewport,
            integrity: integrity,
            peripherals: peripherals,
            onRunQuickCheck: () {},
          );

          expect(find.text('Terminal Health'), findsOneWidget);
          expect(find.text('CORE INTEGRITY CHECKS'), findsOneWidget);
          expect(find.text('Device Integrity'), findsOneWidget);
          expect(find.text('Verified'), findsOneWidget);
          expect(find.text('Hardware & SIM Binding'), findsOneWidget);
          expect(find.text('Matched'), findsOneWidget);
          expect(find.text('Server Clock Sync'), findsOneWidget);
          expect(find.text('Synced · +/-0.2s'), findsOneWidget);
          expect(find.textContaining('±'), findsNothing);
          expect(find.textContaining('□'), findsNothing);
          for (final label in const <String>[
            'Device Integrity',
            'Hardware & SIM Binding',
            'Server Clock Sync',
            'Transaction Journal',
          ]) {
            final labelWidget = tester.widget<Text>(find.text(label));
            expect(labelWidget.maxLines, 1);
            expect(labelWidget.softWrap, isFalse);
          }
          expect(find.text('Transaction Journal'), findsOneWidget);
          expect(find.text('Clean · 0 pending'), findsOneWidget);
          expect(find.text('HARDWARE PERIPHERALS'), findsOneWidget);
          expect(find.text('EDC Terminal'), findsOneWidget);
          expect(find.text('PAX A920 (Connected)'), findsOneWidget);
          expect(find.text('Receipt Printer'), findsOneWidget);
          expect(find.text('ESC/POS (Paper OK)'), findsOneWidget);
          expect(find.text('Security check valid for 23 hours'), findsOneWidget);
          expect(find.text('Run Quick Check'), findsOneWidget);
          expect(find.text('Done'), findsOneWidget);
          expect(find.byTooltip('Close'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semanticsHandle.dispose();
        }
      });
    }

    testWidgets('refreshes live state on Run Quick Check and dismisses cleanly', (tester) async {
      var checkCount = 0;
      final integrity = ValueNotifier<TerminalIntegritySnapshot>(
        const TerminalIntegritySnapshot(
          deviceIntegrity: IntegrityCheckStatus.verified,
          hardwareSimBinding: IntegrityCheckStatus.verified,
          serverClockDriftMs: 2600,
          walUnresolvedCount: 1,
          attestationTtlHours: 1,
        ),
      );
      final peripherals = ValueNotifier<PeripheralHealthSnapshot>(
        const PeripheralHealthSnapshot(
          edcStatus: EdcHealthStatus.disconnected,
          printerStatus: PrinterStatus.paperOut,
        ),
      );
      addTearDown(integrity.dispose);
      addTearDown(peripherals.dispose);

      await pumpModalHost(
        tester,
        viewport: const Size(1180, 820),
        integrity: integrity,
        peripherals: peripherals,
        onRunQuickCheck: () {
          checkCount += 1;
          integrity.value = const TerminalIntegritySnapshot.nominal();
          peripherals.value = const PeripheralHealthSnapshot.nominal();
        },
      );

      expect(find.text('Skew Exceeds 2.0s'), findsOneWidget);
      expect(find.text('1 unresolved'), findsOneWidget);
      expect(find.text('Disconnected'), findsOneWidget);
      expect(find.text('Paper Out'), findsOneWidget);
      expect(find.text('Security check valid for 1 hour'), findsOneWidget);

      await tester.tap(find.text('Run Quick Check'));
      await tester.pumpAndSettle();

      expect(checkCount, 1);
      expect(find.text('Synced · +/-0.2s'), findsOneWidget);
      expect(find.text('Clean · 0 pending'), findsOneWidget);
      expect(find.text('PAX A920 (Connected)'), findsOneWidget);
      expect(find.text('ESC/POS (Paper OK)'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Terminal Health'), findsNothing);

      await tester.tap(find.text('Open Diagnostics'));
      await tester.pumpAndSettle();
      expect(find.text('Terminal Health'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Terminal Health'), findsNothing);
    });

    testWidgets('long device names stay inside the panel', (tester) async {
      final integrity = ValueNotifier<TerminalIntegritySnapshot>(
        const TerminalIntegritySnapshot.nominal(),
      );
      final peripherals = ValueNotifier<PeripheralHealthSnapshot>(
        const PeripheralHealthSnapshot(
          edcStatus: EdcHealthStatus.connected,
          printerStatus: PrinterStatus.paperOk,
          edcModelLabel: 'Hardware Simulator EDC Terminal Front Counter',
          printerModelLabel: 'Front Counter Thermal Receipt Printer 80mm',
        ),
      );
      addTearDown(integrity.dispose);
      addTearDown(peripherals.dispose);

      await pumpModalHost(
        tester,
        viewport: const Size(1180, 820),
        integrity: integrity,
        peripherals: peripherals,
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Front Counter Thermal Receipt Printer 80mm (Paper OK)'), findsOneWidget);
    });

    testWidgets('redacts raw Bluetooth MAC, SQLite offset, and key material (SEC-02/03)', (
      tester,
    ) async {
      final integrity = ValueNotifier<TerminalIntegritySnapshot>(
        const TerminalIntegritySnapshot(
          deviceIntegrity: IntegrityCheckStatus.failed,
          hardwareSimBinding: IntegrityCheckStatus.failed,
          serverClockDriftMs: 100,
          walUnresolvedCount: 2,
          attestationTtlHours: 0,
        ),
      );
      final peripherals = ValueNotifier<PeripheralHealthSnapshot>(
        const PeripheralHealthSnapshot(
          edcStatus: EdcHealthStatus.connected,
          edcModelLabel:
              'PAX A920 Bluetooth MAC: 88:C6:22:A1:0F:22 '
              'offset=0x4a2f deadbeefdeadbeefdeadbeefdeadbeef',
          printerStatus: PrinterStatus.bluetoothTimeout,
          printerModelLabel: 'ESC/POS 88:C6:22:A1 key=secret123 pos.db',
        ),
      );
      addTearDown(integrity.dispose);
      addTearDown(peripherals.dispose);

      await pumpModalHost(
        tester,
        viewport: const Size(390, 844),
        integrity: integrity,
        peripherals: peripherals,
      );

      expect(find.text('Security Violation'), findsOneWidget);
      expect(find.text('Mismatch'), findsOneWidget);
      expect(find.text('Security check expired'), findsOneWidget);
      expect(find.text('Bluetooth Timeout'), findsOneWidget);

      final renderedTexts = tester
          .widgetList<Text>(find.byType(Text))
          .map((w) => w.data ?? '')
          .join(' ');
      expect(renderedTexts, isNot(contains('88:C6:22:A1')));
      expect(renderedTexts, isNot(contains('0F:22')));
      expect(renderedTexts, isNot(contains('offset=0x4a2f')));
      expect(renderedTexts, isNot(contains('deadbeef')));
      expect(renderedTexts, isNot(contains('secret123')));
      expect(renderedTexts, isNot(contains('pos.db')));
    });

    test('clamps negative walUnresolvedCount consistently across walStatus and walLabel', () {
      const snapshot = TerminalIntegritySnapshot(
        deviceIntegrity: IntegrityCheckStatus.verified,
        hardwareSimBinding: IntegrityCheckStatus.verified,
        serverClockDriftMs: 100,
        walUnresolvedCount: -3,
        attestationTtlHours: 12,
      );

      expect(snapshot.safeWalUnresolvedCount, 0);
      expect(snapshot.walStatus, IntegrityCheckStatus.verified);
      expect(snapshot.walLabel(const BootShiftStringsEn()), 'Clean · 0 pending');
    });

    test('formats clockSyncLabel without unsupported plus-minus glyph', () {
      expect(
        const TerminalIntegritySnapshot.nominal(
          serverClockDriftMs: 0,
        ).clockSyncLabel(const BootShiftStringsEn()),
        'Synced · +/-0.0s',
      );
      expect(
        const TerminalIntegritySnapshot.nominal().clockSyncLabel(const BootShiftStringsEn()),
        'Synced · +/-0.2s',
      );
      expect(
        const TerminalIntegritySnapshot(
          deviceIntegrity: IntegrityCheckStatus.verified,
          hardwareSimBinding: IntegrityCheckStatus.verified,
          serverClockDriftMs: 2600,
          walUnresolvedCount: 0,
          attestationTtlHours: 12,
        ).clockSyncLabel(const BootShiftStringsEn()),
        'Skew Exceeds 2.0s',
      );
      expect(
        const TerminalIntegritySnapshot(
          deviceIntegrity: IntegrityCheckStatus.verified,
          hardwareSimBinding: IntegrityCheckStatus.verified,
          serverClockDriftMs: 0,
          walUnresolvedCount: 0,
          attestationTtlHours: 12,
          isChecking: true,
        ).clockSyncLabel(const BootShiftStringsEn()),
        'Checking...',
      );
    });
  });
}
