import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/features/supervisor_console/application/coa_ledger_line.dart';
import 'package:aegistill_mpos/features/supervisor_console/presentation/widgets/transaction_detail_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders 05C TransactionDetailDrawer, CoA disclosure, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var reversalTriggered = false;

        const lines = <CoaLedgerLine>[
          CoaLedgerLine(
            accountCode: '1020',
            accountName: 'EDC_SETTLEMENT_RECEIVABLE',
            debitMinor: 111000,
            creditMinor: 0,
          ),
          CoaLedgerLine(
            accountCode: '4010',
            accountName: 'GROSS_SALES',
            debitMinor: 0,
            creditMinor: 100000,
          ),
          CoaLedgerLine(
            accountCode: '2010',
            accountName: 'TAX_PAYABLE',
            debitMinor: 0,
            creditMinor: 11000,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AegisTheme.light,
            home: Scaffold(
              body: TransactionDetailDrawer(
                orderId: '20261201501',
                statusLabel: 'Settled',
                operatorId: 'op-cashier-01',
                timestampLabel: '14:22 WITA',
                railLabel: 'EDC Card',
                maskedPan: '**** 4242',
                rrn: '900112233445',
                authCode: 'A12345',
                tid: 'TID-01',
                originalMinor: 111000,
                refundedMinor: 0,
                availableMinor: 111000,
                batchOpen: false,
                ledgerLines: lines,
                onTriggerReversal: () => reversalTriggered = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ledger Balanced'), findsOneWidget);
        expect(find.text('Double-Entry Verification (Balanced)'), findsNothing);
        expect(find.text('Payment Details'), findsOneWidget);
        expect(find.textContaining('op-cashier-01'), findsNothing);
        final cta = find.byKey(const ValueKey<String>('drawer-reversal-cta'));
        await tester.ensureVisible(cta);
        await tester.pumpAndSettle();
        await tester.tap(cta);
        await tester.pumpAndSettle();
        expect(reversalTriggered, isTrue);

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
