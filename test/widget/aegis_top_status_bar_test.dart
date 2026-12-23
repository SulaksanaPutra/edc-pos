import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_top_status_bar.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_segmented_control.dart';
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
    testWidgets('preShift renders store identity and peripheral pills at 1180 and 390', (
      tester,
    ) async {
      var sysTaps = 0;
      final widget = AegisTopStatusBar.preShift(
        storeName: 'Kala Roastery',
        branchCode: 'BALI-01',
        terminalId: 'POS-TERM-04',
        onSystemStatusTap: () => sysTaps++,
      );

      await tester.pumpWidget(_wrap(widget));
      expect(find.text('Kala Roastery · BALI-01'), findsOneWidget);
      expect(find.text('POS-TERM-04'), findsOneWidget);
      await tester.tap(find.text('System Ready'));
      await tester.pump();
      expect(sysTaps, 1);

      await tester.pumpWidget(_wrap(widget, width: 390));
      expect(find.text('Kala Roastery · BALI-01'), findsOneWidget);
    });

    testWidgets('activeRegister shows exception and offline queue pills and fires callbacks', (
      tester,
    ) async {
      var sessionTaps = 0;
      var excTaps = 0;
      var queueTaps = 0;

      await tester.pumpWidget(
        _wrap(
          AegisTopStatusBar.activeRegister(
            storeName: 'Kala Roastery',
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

      await tester.tap(find.text('Kala Roastery'));
      await tester.tap(find.text('2 Exceptions'));
      await tester.tap(find.text('Offline · 3 Queued'));
      await tester.pump();

      expect(sessionTaps, 1);
      expect(excTaps, 1);
      expect(queueTaps, 1);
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
