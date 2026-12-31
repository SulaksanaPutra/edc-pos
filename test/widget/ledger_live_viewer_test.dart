import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/features/chaos_console/application/live_ledger_row.dart';
import 'package:pos/features/chaos_console/presentation/widgets/ledger_live_viewer.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders Light-Mode 06B LedgerLiveViewer with IDR zero-delta and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var wentBack = false;
        const rows = <LiveLedgerRow>[
          LiveLedgerRow(
            sequence: 1,
            accountCode: '1010',
            accountName: 'CASH',
            debitMinor: 111000,
            creditMinor: 0,
            entryHashPrefix: 'a1b2c3d4',
          ),
          LiveLedgerRow(
            sequence: 2,
            accountCode: '4010',
            accountName: 'GROSS_SALES',
            debitMinor: 0,
            creditMinor: 100000,
            entryHashPrefix: 'e5f60718',
          ),
          LiveLedgerRow(
            sequence: 3,
            accountCode: '2010',
            accountName: 'TAX_PAYABLE',
            debitMinor: 0,
            creditMinor: 11000,
            entryHashPrefix: '9a0b1c2d',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: LedgerLiveViewer(
                ledgerHeadSequence: 3,
                rows: rows,
                onBackToRegister: () => wentBack = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ledger Balanced'), findsOneWidget);
        expect(find.text('Total debits equal total credits (no difference).'), findsOneWidget);
        expect(find.text('Latest Entry #3'), findsOneWidget);
        expect(find.textContaining('LEDGER_HEAD'), findsNothing);
        expect(find.textContaining('SUM(DR)'), findsNothing);
        expect(find.textContaining('SUM(CR)'), findsNothing);
        expect(find.textContaining('CoA'), findsNothing);

        final backBtn = find.byKey(const ValueKey<String>('ledger-back-register-btn'));
        await tester.ensureVisible(backBtn);
        await tester.pumpAndSettle();
        await tester.tap(backBtn);
        await tester.pumpAndSettle();
        expect(wentBack, isTrue);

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

  testWidgets('renders empty state and unbalanced copy clearly', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: LedgerLiveViewer(
            ledgerHeadSequence: 0,
            rows: const <LiveLedgerRow>[],
            onBackToRegister: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Latest Entry #0'), findsOneWidget);
    expect(
      find.text('No ledger entries yet. Complete a transaction to see entries here.'),
      findsOneWidget,
    );
    expect(find.text('Ledger Balanced'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: LedgerLiveViewer(
            ledgerHeadSequence: 1,
            rows: const <LiveLedgerRow>[
              LiveLedgerRow(
                sequence: 1,
                accountCode: '1010',
                accountName: 'CASH',
                debitMinor: 11000,
                creditMinor: 0,
                entryHashPrefix: 'a1b2c3d4',
              ),
            ],
            onBackToRegister: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ledger Out of Balance'), findsOneWidget);
    expect(find.text('Debits and credits differ by Rp 11.000.'), findsOneWidget);
  });
}
