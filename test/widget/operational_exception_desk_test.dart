import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/features/supervisor_console/application/exception_desk_item.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/operational_exception_desk.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders 05A OperationalExceptionDesk, double-payment guard, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        ExceptionDeskItem? elevatedItem;

        const items = <ExceptionDeskItem>[
          ExceptionDeskItem(
            exceptionId: 'EXC-01',
            exceptionType: 'lateQris',
            orderId: '20261201201',
            summary: 'Late QRIS webhook received after terminal expiry.',
            amountMinor: 75000,
            targetOrderAlreadyPaid: true,
          ),
          ExceptionDeskItem(
            exceptionId: 'EXC-02',
            exceptionType: 'pendingAutoReversal',
            orderId: '20261201202',
            summary: 'EDC charge timed out awaiting reversal inquiry.',
            amountMinor: 150000,
            targetOrderAlreadyPaid: false,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: OperationalExceptionDesk(
                items: items,
                onRequestSupervisorAction: (item) => elevatedItem = item,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Double-Payment Guard Active'), findsOneWidget);
        expect(find.text('Auto-Refund'), findsOneWidget);
        expect(find.textContaining('webhook'), findsNothing);
        expect(find.textContaining('post-expiry'), findsNothing);

        final cta = find.byKey(const ValueKey<String>('exception-cta-EXC-01'));
        await tester.ensureVisible(cta);
        await tester.pumpAndSettle();
        await tester.tap(cta);
        await tester.pumpAndSettle();
        expect(elevatedItem?.exceptionId, 'EXC-01');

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
