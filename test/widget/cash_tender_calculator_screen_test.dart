import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/features/payment_execution/application/cash_rounding_calculator.dart';
import 'package:aegistill_mpos/features/payment_execution/application/cash_settlement_journal.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/cash_tender_calculator_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CashRoundingCalculator applies exact Rp 50 half-to-even rounding and balanced journal', () {
    expect(CashRoundingCalculator.roundHalfToEvenRp50(50025), 50000);
    expect(CashRoundingCalculator.roundHalfToEvenRp50(50075), 50100);
    expect(CashRoundingCalculator.roundHalfToEvenRp50(50010), 50000);
    expect(CashRoundingCalculator.roundHalfToEvenRp50(50040), 50050);

    final downJournal = CashRoundingCalculator.buildJournal(grossSalesMinor: 45000, taxMinor: 5025);
    expect(downJournal.cashDebitMinor, 50000);
    expect(downJournal.roundingAdjMinor, -25);
    expect(downJournal.isBalanced, isTrue);

    final upJournal = CashRoundingCalculator.buildJournal(grossSalesMinor: 45000, taxMinor: 5075);
    expect(upJournal.cashDebitMinor, 50100);
    expect(upJournal.roundingAdjMinor, 25);
    expect(upJournal.isBalanced, isTrue);
  });

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders 03E Cash Tender calculator, quick chips, live change, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        CashSettlementJournal? committedJournal;
        int? committedChange;

        await tester.pumpWidget(
          MaterialApp(
            theme: AegisTheme.light,
            home: Scaffold(
              body: CashTenderCalculatorScreen(
                grossSalesMinor: 45000,
                taxMinor: 5075,
                onCompleteCashPayment:
                    ({required tenderedMinor, required changeDueMinor, required journal}) {
                      committedJournal = journal;
                      committedChange = changeDueMinor;
                    },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('cash-rounding-delta-pill')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('cash-quick-chip-1')));
        await tester.pumpAndSettle();

        final completeBtn = find.byKey(const ValueKey<String>('cash-complete-btn'));
        await tester.ensureVisible(completeBtn);
        await tester.pumpAndSettle();
        await tester.tap(completeBtn);
        await tester.pumpAndSettle();

        expect(committedJournal, isNotNull);
        expect(committedJournal?.isBalanced, isTrue);
        expect(committedChange, 49900);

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
