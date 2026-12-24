import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/features/receipt_offline/presentation/widgets/offline_queue_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
            theme: AegisTheme.light,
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

        expect(find.byKey(const ValueKey<String>('offline-kpi-count')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('offline-kpi-exposure')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('offline-tab-declined')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('offline-declined-summary')), findsOneWidget);

        final syncBtn = find.byKey(const ValueKey<String>('offline-sync-now-btn'));
        await tester.ensureVisible(syncBtn);
        await tester.pumpAndSettle();
        await tester.tap(syncBtn);
        await tester.pumpAndSettle();
        expect(synced, isTrue);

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
