import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/features/payment_execution/application/cash_rounding_calculator.dart';
import 'package:pos/features/payment_execution/application/cash_settlement_journal.dart';
import 'package:pos/features/payment_execution/presentation/screens/cash_tender_calculator_screen.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  test('CashRoundingCalculator applies exact Rp 50 half-to-even rounding and balanced journal', () {
    const calculator = CashRoundingCalculator(idrStoreMoney);
    expect(calculator.payableMinor(50025), 50000);
    expect(calculator.payableMinor(50075), 50100);
    expect(calculator.payableMinor(50010), 50000);
    expect(calculator.payableMinor(50040), 50050);

    final downJournal = calculator.buildJournal(grossSalesMinor: 45000, taxMinor: 5025);
    expect(downJournal.cashDebitMinor, 50000);
    expect(downJournal.roundingAdjMinor, -25);
    expect(downJournal.isBalanced, isTrue);

    final upJournal = calculator.buildJournal(grossSalesMinor: 45000, taxMinor: 5075);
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
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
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

        final keypad = tester.widget<PosNumericKeypad>(find.byType(PosNumericKeypad));
        expect(keypad.mode, KeypadMode.currencyGrid);

        final chip1Finder = find.byKey(const ValueKey<String>('cash-quick-chip-1'));
        expect(tester.widget<PosFilterChip>(chip1Finder).selected, isFalse);

        await tester.tap(chip1Finder);
        await tester.pumpAndSettle();

        expect(tester.widget<PosFilterChip>(chip1Finder).selected, isTrue);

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
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  testWidgets('shared PosNumericKeypad updates tendered amount and change due', (tester) async {
    int? committedTendered;
    int? committedChange;

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: CashTenderCalculatorScreen(
            grossSalesMinor: 45000,
            taxMinor: 5075,
            onCompleteCashPayment:
                ({required tenderedMinor, required changeDueMinor, required journal}) {
                  committedTendered = tenderedMinor;
                  committedChange = changeDueMinor;
                },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-6')));
    await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-0')));
    await tester.tap(find.byKey(const ValueKey<String>('keypad-triple-zero')));
    await tester.pumpAndSettle();

    expect(find.text('Rp 60.000'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('keypad-backspace')));
    await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-5')));
    await tester.pumpAndSettle();

    expect(find.text('Rp 60.005'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('cash-complete-btn')));
    await tester.pumpAndSettle();

    expect(committedTendered, 60005);
    expect(committedChange, 9905);
  });
}
