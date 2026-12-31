import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/shells/barcode_and_qr_scanner_modal.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/enums/operator_role.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

const List<Operator> _testOperators = <Operator>[
  Operator(
    id: 'op-cashier-01',
    displayName: 'Ayu Pratiwi',
    shortName: 'Ayu P.',
    role: OperatorRole.staff,
    pinHash: 'sha256:cashier_test',
  ),
  Operator(
    id: 'op-supervisor-01',
    displayName: 'Made Wijaya',
    shortName: 'Made W.',
    role: OperatorRole.supervisor,
    pinHash: 'sha256:supervisor_test',
  ),
];

void main() {
  Future<void> pumpScanner(
    WidgetTester tester, {
    required Size size,
    required ScannerMode mode,
    List<Operator> operators = _testOperators,
    ValueChanged<ScannerResult>? onScanResult,
    ValueChanged<Operator>? onOperatorResolved,
    ValueChanged<String>? onOverridePayloadCaptured,
    Stream<String>? simulatedScanStream,
    String? mockScanPayload,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: BarcodeAndQrScannerModal(
            mode: mode,
            operators: operators,
            useMockViewfinder: true,
            mockScanPayload: mockScanPayload,
            simulatedScanStream: simulatedScanStream,
            onScanResult: onScanResult,
            onOperatorResolved: onOperatorResolved,
            onOverridePayloadCaptured: onOverridePayloadCaptured,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('BarcodeAndQrScannerModal payload helpers', () {
    test('resolveOperatorBadge matches raw and prefixed active operator IDs', () {
      const inactive = Operator(
        id: 'op-inactive-01',
        displayName: 'Inactive Staff',
        shortName: 'Inactive S.',
        role: OperatorRole.staff,
        pinHash: 'sha256:inactive',
        isActive: false,
      );
      final operators = <Operator>[..._testOperators, inactive];

      expect(
        BarcodeAndQrScannerModal.resolveOperatorBadge('op-cashier-01', operators)?.displayName,
        'Ayu Pratiwi',
      );
      expect(
        BarcodeAndQrScannerModal.resolveOperatorBadge(
          'pos:badge:op-supervisor-01',
          operators,
        )?.displayName,
        'Made Wijaya',
      );
      expect(
        BarcodeAndQrScannerModal.resolveOperatorBadge('badge:op-inactive-01', operators),
        isNull,
      );
      expect(BarcodeAndQrScannerModal.resolveOperatorBadge('unknown-id', operators), isNull);
    });

    test('normalizeOverridePayload trims non-empty payloads', () {
      expect(BarcodeAndQrScannerModal.normalizeOverridePayload('  sig:abc.123  '), 'sig:abc.123');
      expect(BarcodeAndQrScannerModal.normalizeOverridePayload('   '), isNull);
    });
  });

  group('BarcodeAndQrScannerModal widget tests', () {
    testWidgets('operatorBadgeScan resolves via mock viewfinder stream and manual input', (
      tester,
    ) async {
      final streamController = StreamController<String>();
      addTearDown(streamController.close);

      Operator? resolved;
      await pumpScanner(
        tester,
        size: const Size(1180, 820),
        mode: ScannerMode.operatorBadgeScan,
        simulatedScanStream: streamController.stream,
        onOperatorResolved: (op) => resolved = op,
      );

      expect(find.text('Scan Staff Badge'), findsOneWidget);
      expect(find.text('Done Scanning'), findsOneWidget);

      streamController.add('badge:op-cashier-01');
      await tester.pumpAndSettle();

      expect(resolved?.id, 'op-cashier-01');
      expect(find.text('Ayu Pratiwi'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'op-supervisor-01');
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(resolved?.id, 'op-supervisor-01');
      expect(find.text('Made Wijaya'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'op-unknown-99');
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(find.text('Badge not recognized'), findsOneWidget);
    });

    testWidgets('supervisorOverrideQr captures via mock viewfinder and manual paste', (
      tester,
    ) async {
      String? captured;
      ScannerResult? lastResult;

      await pumpScanner(
        tester,
        size: const Size(1180, 820),
        mode: ScannerMode.supervisorOverrideQr,
        mockScanPayload: 'ovr:eyJub25jZSI6IjEyMyJ9.sig',
        onOverridePayloadCaptured: (payload) => captured = payload,
        onScanResult: (result) => lastResult = result,
      );

      expect(find.text('Scan Supervisor Override QR'), findsOneWidget);

      await tester.tap(find.text('Simulate Scan'));
      await tester.pumpAndSettle();

      expect(captured, 'ovr:eyJub25jZSI6IjEyMyJ9.sig');
      expect(lastResult?.mode, ScannerMode.supervisorOverrideQr);
      expect(find.text('Override payload captured'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '  ovr:manual-token.sig  ');
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(captured, 'ovr:manual-token.sig');
    });

    testWidgets('torch toggle switches icon and keeps tooltip accessible', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await pumpScanner(tester, size: const Size(1180, 820), mode: ScannerMode.operatorBadgeScan);

        final torchFinder = find.byTooltip('Toggle flashlight');
        expect(torchFinder, findsOneWidget);
        expect(find.byIcon(LucideIcons.flashlightOff), findsOneWidget);

        await tester.tap(torchFinder);
        await tester.pumpAndSettle();

        expect(find.byIcon(LucideIcons.flashlight), findsOneWidget);
      } finally {
        handle.dispose();
      }
    });

    testWidgets('show() renders a single PosModalSheet without nested card', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      tester.view.physicalSize = const Size(1180, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => unawaited(
                  BarcodeAndQrScannerModal.show(
                    context: context,
                    mode: ScannerMode.operatorBadgeScan,
                    operators: _testOperators,
                    useMockViewfinder: true,
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byType(PosModalSheet), findsOneWidget);
      final closeFinder = find.byTooltip('Close scanner');
      expect(closeFinder, findsOneWidget);
      final closeSize = tester.getSize(closeFinder);
      expect(closeSize.width, greaterThanOrEqualTo(48));
      expect(closeSize.height, greaterThanOrEqualTo(48));
      final closeButton = tester.widget<IconButton>(
        find.ancestor(of: closeFinder, matching: find.byType(IconButton)).first,
      );
      expect(closeButton.style, isNull);
    });

    testWidgets('ScannerErrorFallback hides raw plugin exceptions', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: const Scaffold(
            body: ScannerErrorFallback(
              error: MobileScannerException(
                errorCode: MobileScannerErrorCode.genericError,
                errorDetails: MobileScannerErrorDetails(
                  message: 'The start method did not return a view configuration.',
                ),
              ),
              fallbackHint: 'Enter the badge ID manually below.',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Camera Unavailable'), findsOneWidget);
      expect(find.text('Enter the badge ID manually below.'), findsOneWidget);
      expect(find.textContaining('view configuration'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: const Scaffold(
            body: ScannerErrorFallback(
              error: MobileScannerException(errorCode: MobileScannerErrorCode.permissionDenied),
              fallbackHint: 'Enter the badge ID manually below.',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Camera Permission Needed'), findsOneWidget);
      expect(
        find.text('Allow camera access in settings. Enter the badge ID manually below.'),
        findsOneWidget,
      );
    });

    for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
      testWidgets(
        'passes accessibility guidelines and has zero overflow at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (tester) async {
          final handle = tester.ensureSemantics();
          try {
            await pumpScanner(
              tester,
              size: viewport,
              mode: ScannerMode.operatorBadgeScan,
              mockScanPayload: 'op-cashier-01',
            );

            expect(tester.takeException(), isNull);
            await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
            await expectLater(tester, meetsGuideline(posTextContrastGuideline));
          } finally {
            handle.dispose();
          }
        },
      );
    }
  });
}
