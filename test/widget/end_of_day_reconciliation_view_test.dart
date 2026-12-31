import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/end_of_day_reconciliation_view.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders 05D EndOfDayReconciliationView, cash drawer verification, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var settled = false;

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: EndOfDayReconciliationView(
                batchNumber: 12,
                localWalTotalMinor: 500000,
                edcBatchTotalMinor: 300000,
                acquirerTotalMinor: 420000,
                netVarianceMinor: 0,
                missingRrns: const <String>[],
                expectedCashMinor: 80000,
                countedCashMinor: 80000,
                canSettleBatch: true,
                onSettleBatch: () => settled = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Totals Match'), findsOneWidget);
        expect(find.text('3-Way Match Verified'), findsNothing);
        expect(find.text('Register Total'), findsOneWidget);
        expect(find.text('Card Terminal Total'), findsOneWidget);
        expect(find.text('Bank Settlement Total'), findsOneWidget);
        expect(find.text('Difference'), findsOneWidget);
        expect(find.text('Close Batch #12 & End Shift'), findsOneWidget);

        final settleBtn = find.byKey(const ValueKey<String>('eod-settle-batch-btn'));
        await tester.ensureVisible(settleBtn);
        await tester.pumpAndSettle();
        await tester.tap(settleBtn);
        await tester.pumpAndSettle();
        expect(settled, isTrue);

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
}
