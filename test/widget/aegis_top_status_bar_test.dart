import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_top_status_bar.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_segmented_control.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget bar, {double width = 1180}) {
  return MaterialApp(
    theme: AegisTheme.light,
    home: Scaffold(
      backgroundColor: AegisColors.surface,
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: bar),
      ),
    ),
  );
}

void main() {
  group('AegisTopStatusBar', () {
    testWidgets('preShift shows only storeName and flush-right neutral dotless pills', (
      tester,
    ) async {
      var sysTaps = 0;
      final widget = AegisTopStatusBar.preShift(
        storeName: 'Dummy Store',
        branchCode: 'BALI-01',
        terminalId: 'POS-TERM-04',
        onSystemStatusTap: () => sysTaps++,
      );

      tester.view.physicalSize = const Size(1180, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(widget));
      expect(find.text('Dummy Store'), findsOneWidget);
      expect(find.text('Dummy Store · BALI-01'), findsNothing);
      expect(find.text('POS-TERM-04'), findsNothing);

      final pills = tester.widgetList<AegisStatusPill>(find.byType(AegisStatusPill)).toList();
      expect(pills, hasLength(3));
      for (final pill in pills) {
        expect(pill.showDot, isFalse);
        expect(pill.tone, AegisStatusTone.neutral);
        expect(pill.isLive, isTrue);
      }

      final printerRight = tester.getRect(find.widgetWithText(AegisStatusPill, 'Printer')).right;
      expect(printerRight, closeTo(1180 - AegisSpacing.pageMargin, 1.0));

      await tester.tap(find.text('System Ready'));
      await tester.pump();
      expect(sysTaps, 1);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(_wrap(widget, width: 390));
      expect(find.text('Dummy Store'), findsOneWidget);
      expect(find.text('POS-TERM-04'), findsNothing);
      final trigger = find.byKey(const ValueKey<String>('status-bar-dropdown-trigger'));
      expect(trigger, findsOneWidget);
      expect(find.text('Status'), findsOneWidget);
      expect(find.byType(AegisStatusPill), findsNothing);
      final triggerRect = tester.getRect(trigger);
      expect(triggerRect.width, greaterThanOrEqualTo(48));
      expect(triggerRect.height, greaterThanOrEqualTo(48));
      final storeRect = tester.getRect(find.text('Dummy Store'));
      expect((storeRect.center.dy - triggerRect.center.dy).abs(), lessThanOrEqualTo(4.0));

      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(find.text('System Ready'), findsOneWidget);
      expect(find.text('EDC'), findsOneWidget);
      expect(find.text('Printer'), findsOneWidget);
      await tester.tap(find.text('System Ready'));
      await tester.pumpAndSettle();
      expect(sysTaps, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('activeRegister shows exception and offline queue pills and fires callbacks', (
      tester,
    ) async {
      var sessionTaps = 0;
      var excTaps = 0;
      var queueTaps = 0;

      tester.view.physicalSize = const Size(1180, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _wrap(
          AegisTopStatusBar.activeRegister(
            storeName: 'Dummy Store',
            registerLabel: 'Register 01',
            cashierShortName: 'Ayu P.',
            exceptionCount: 2,
            isOffline: true,
            offlineQueuedCount: 3,
            onSessionTap: () => sessionTaps++,
            onExceptionTap: () => excTaps++,
            onOfflineQueueTap: () => queueTaps++,
          ),
        ),
      );

      expect(find.text('2 Exceptions'), findsOneWidget);
      expect(find.text('Offline · 3 Queued'), findsOneWidget);
      expect(find.text('System Ready'), findsNothing);
      expect(find.text('EDC'), findsNothing);
      expect(find.text('Printer'), findsNothing);
      expect(find.byKey(const ValueKey<String>('session-health-alert-indicator')), findsNothing);

      final pills = tester.widgetList<AegisStatusPill>(find.byType(AegisStatusPill)).toList();
      expect(pills, hasLength(2));
      for (final pill in pills) {
        expect(pill.showDot, isFalse);
        expect(pill.isLive, isTrue);
      }
      final excPill = tester.widget<AegisStatusPill>(
        find.widgetWithText(AegisStatusPill, '2 Exceptions'),
      );
      expect(excPill.tone, AegisStatusTone.warning);
      final offlinePill = tester.widget<AegisStatusPill>(
        find.widgetWithText(AegisStatusPill, 'Offline · 3 Queued'),
      );
      expect(offlinePill.tone, AegisStatusTone.neutral);

      await tester.tap(find.text('Dummy Store'));
      await tester.tap(find.text('2 Exceptions'));
      await tester.tap(find.text('Offline · 3 Queued'));
      await tester.pump();

      expect(sessionTaps, 1);
      expect(excTaps, 1);
      expect(queueTaps, 1);
    });

    testWidgets('activeRegister collapses alert chips into compact dropdown on mobile', (
      tester,
    ) async {
      var excTaps = 0;
      var queueTaps = 0;

      tester.view.physicalSize = const Size(1180, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _wrap(
          AegisTopStatusBar.activeRegister(
            storeName: 'Dummy Store',
            registerLabel: 'Register 01',
            cashierShortName: 'Ayu P.',
            exceptionCount: 2,
            isOffline: true,
            offlineQueuedCount: 3,
            onExceptionTap: () => excTaps++,
            onOfflineQueueTap: () => queueTaps++,
          ),
          width: 390,
        ),
      );

      final trigger = find.byKey(const ValueKey<String>('status-bar-dropdown-trigger'));
      expect(trigger, findsOneWidget);
      expect(find.text('2 Exceptions'), findsOneWidget);
      expect(find.text('Offline · 3 Queued'), findsNothing);
      expect(find.text('System Ready'), findsNothing);
      expect(find.text('EDC'), findsNothing);
      expect(find.text('Printer'), findsNothing);
      expect(find.byType(AegisStatusPill), findsNothing);

      final triggerRect = tester.getRect(trigger);
      expect(triggerRect.width, greaterThanOrEqualTo(48));
      expect(triggerRect.height, greaterThanOrEqualTo(48));
      final storeRect = tester.getRect(find.text('Dummy Store'));
      expect(triggerRect.top, lessThan(storeRect.bottom));

      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(find.text('2 Exceptions'), findsNWidgets(2));
      expect(find.text('Offline · 3 Queued'), findsOneWidget);
      expect(find.text('System Ready'), findsNothing);
      expect(find.text('EDC'), findsNothing);
      expect(find.text('Printer'), findsNothing);

      await tester.tap(find.text('2 Exceptions').last);
      await tester.pumpAndSettle();
      expect(excTaps, 1);

      await tester.tap(trigger);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Offline · 3 Queued'));
      await tester.pumpAndSettle();
      expect(queueTaps, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('activeRegister surfaces session trigger alert indicator for health faults', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const AegisTopStatusBar.activeRegister(
            storeName: 'Dummy Store',
            registerLabel: 'Register 01',
            cashierShortName: 'Ayu P.',
          ),
          width: 390,
        ),
      );
      expect(find.byType(AegisStatusPill), findsNothing);
      expect(find.byKey(const ValueKey<String>('session-health-alert-indicator')), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrap(
          const AegisTopStatusBar.activeRegister(
            storeName: 'Dummy Store',
            registerLabel: 'Register 01',
            cashierShortName: 'Ayu P.',
            printerStatusTone: AegisStatusTone.warning,
          ),
        ),
      );
      expect(find.byKey(const ValueKey<String>('session-health-alert-indicator')), findsOneWidget);
      expect(find.text('Printer'), findsNothing);

      await tester.pumpWidget(
        _wrap(
          const AegisTopStatusBar.activeRegister(
            storeName: 'Dummy Store',
            registerLabel: 'Register 01',
            cashierShortName: 'Ayu P.',
            edcStatusTone: AegisStatusTone.critical,
          ),
        ),
      );
      expect(find.byKey(const ValueKey<String>('session-health-alert-indicator')), findsOneWidget);
      expect(find.text('EDC'), findsNothing);
    });

    testWidgets('paymentExecution locks back navigation when isBackLocked is true', (tester) async {
      var backTaps = 0;

      await tester.pumpWidget(
        _wrap(
          AegisTopStatusBar.paymentExecution(
            title: 'Card Tap · EDC',
            currentStep: 2,
            totalSteps: 3,
            isBackLocked: true,
            onBack: () => backTaps++,
          ),
        ),
      );

      expect(find.text('Step 2 of 3'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      await tester.tap(find.text('Back'));
      await tester.pump();
      expect(backTaps, 0);
    });

    testWidgets('receiptPostAuth, supervisorConsole, and chaosStagingGuard render cleanly', (
      tester,
    ) async {
      var backToRegister = 0;
      String? selectedTab;

      await tester.pumpWidget(
        _wrap(
          const AegisTopStatusBar.receiptPostAuth(
            terminalId: 'POS-TERM-04',
            cashierShortName: 'Ayu P.',
          ),
        ),
      );
      expect(find.text('Terminal POS-TERM-04 · Cashier: Ayu P.'), findsOneWidget);
      expect(find.text('Online'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          AegisTopStatusBar.supervisorConsole(
            title: 'Supervisor Console',
            batchNumber: 42,
            isBatchOpen: true,
            tabs: const <AegisSegmentOption<String>>[
              AegisSegmentOption<String>(value: 'exceptions', label: 'Exceptions'),
              AegisSegmentOption<String>(value: 'eod', label: 'EOD'),
            ],
            selectedTabValue: 'exceptions',
            onBackToRegister: () => backToRegister++,
            onTabChanged: (value) => selectedTab = value,
          ),
        ),
      );
      expect(find.text('Batch #42 · Open'), findsOneWidget);
      await tester.tap(find.text('EOD'));
      await tester.pump();
      expect(selectedTab, 'eod');

      await tester.pumpWidget(
        _wrap(
          AegisTopStatusBar.chaosStagingGuard(onBackToRegister: () => backToRegister++),
          width: 390,
        ),
      );
      expect(find.text('staging_mock · MOCK_HAL_V2'), findsOneWidget);
      await tester.tap(find.text('Register'));
      await tester.pump();
      expect(backToRegister, 1);
    });
  });
}
