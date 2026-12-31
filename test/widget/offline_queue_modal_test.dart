import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/offline_queue_modal.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders 04C OfflineQueueModal KPIs, tabs, Sync Now, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var synced = false;
        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: Center(
                child: OfflineQueueModal(
                  queuedCount: 3,
                  aggregateExposureMinor: 450000,
                  declinedCount: 1,
                  isOnline: true,
                  onSyncNow: () => synced = true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Waiting to Sync'), findsOneWidget);
        expect(find.text('Total Amount'), findsOneWidget);
        expect(find.text('3 payments waiting to sync. They expire after 4 hours.'), findsOneWidget);
        expect(find.text('Sync Now'), findsOneWidget);

        final kpiLabelText = tester.widget<Text>(find.text('Waiting to Sync'));
        expect(kpiLabelText.style?.fontSize, PosTypography.labelMd.fontSize);

        final kpiCountText = tester.widget<Text>(
          find.byKey(const ValueKey<String>('offline-kpi-count')),
        );
        expect(kpiCountText.style?.fontSize, PosTypography.headlineMd.fontSize);

        final kpiExposureText = tester.widget<PosCurrencyText>(
          find.byKey(const ValueKey<String>('offline-kpi-exposure')),
        );
        expect(kpiExposureText.style?.fontSize, PosTypography.headlineMd.fontSize);

        for (final banned in const <String>[
          'FIFO',
          'monotonic',
          'TTL',
          'Txns',
          'Exposure',
          'Replay',
          'Quarantined',
        ]) {
          expect(find.textContaining(banned, findRichText: true), findsNothing);
        }

        await tester.tap(find.byKey(const ValueKey<String>('offline-tab-declined')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('offline-declined-summary')), findsOneWidget);
        expect(find.text('1 Declined Payment Needs Review'), findsOneWidget);
        expect(find.text('Ask a supervisor to review declined payments.'), findsOneWidget);

        final syncBtn = find.byKey(const ValueKey<String>('offline-sync-now-btn'));
        await tester.ensureVisible(syncBtn);
        await tester.pumpAndSettle();
        await tester.tap(syncBtn);
        await tester.pumpAndSettle();
        expect(synced, isTrue);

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

  testWidgets('shows plain empty-state copy when queue and declined counts are zero', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Center(
            child: OfflineQueueModal(
              queuedCount: 0,
              aggregateExposureMinor: 0,
              declinedCount: 0,
              isOnline: true,
              onSyncNow: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No payments waiting to sync.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('offline-tab-declined')));
    await tester.pumpAndSettle();
    expect(find.text('No Declined Payments'), findsOneWidget);
    expect(find.text('All synced payments went through.'), findsOneWidget);
  });
}
