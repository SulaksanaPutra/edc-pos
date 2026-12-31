import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/domain/enums/payment_method_kind.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/transaction_history_view.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders 05B TransactionHistoryView, filters, QR scan trigger, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var qrOpened = false;
        TransactionHistoryEntry? selected;

        const entries = <TransactionHistoryEntry>[
          TransactionHistoryEntry(
            orderId: '20261201501',
            rrn: '900112233445',
            authCode: 'A12345',
            maskedPan: '**** 4242',
            paymentMethod: PaymentMethodKind.edcCard,
            status: TransactionStatus.settled,
            amountMinor: 125000,
            timestampLabel: '14:22 WITA',
          ),
          TransactionHistoryEntry(
            orderId: '20261201502',
            rrn: '-',
            authCode: '-',
            maskedPan: '-',
            paymentMethod: PaymentMethodKind.cash,
            status: TransactionStatus.settled,
            amountMinor: 42000,
            timestampLabel: '14:25 WITA',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: TransactionHistoryView(
                entries: entries,
                searchQuery: '',
                selectedStatus: TransactionStatus.settled,
                onSearchChanged: (_) {},
                onStatusSelected: (_) {},
                onSelectEntry: (entry) => selected = entry,
                onOpenReceiptQrScan: () => qrOpened = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('RRN -'), findsNothing);
        expect(find.textContaining('- · -'), findsNothing);

        final qrBtn = find.byKey(const ValueKey<String>('history-qr-scan-btn'));
        await tester.ensureVisible(qrBtn);
        await tester.pumpAndSettle();
        await tester.tap(qrBtn);
        await tester.pumpAndSettle();
        expect(qrOpened, isTrue);

        final row = find.byKey(const ValueKey<String>('history-row-20261201501'));
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(selected?.orderId, '20261201501');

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
