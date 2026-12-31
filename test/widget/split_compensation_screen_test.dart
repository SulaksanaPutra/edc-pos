import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/features/payment_execution/application/split_compensation_journal.dart';
import 'package:pos/features/payment_execution/presentation/screens/split_compensation_screen.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  test('SplitCompensationJournal posts balanced offsetting lines or logs stuckCompensation', () {
    final reversed = SplitCompensationJournal.forReleaseHold(
      legId: 'leg-1',
      idempotencyKey: 'idem-leg-1',
      amountMinor: 55000,
      rollbackSucceeded: true,
    );
    expect(reversed.isBalanced, isTrue);
    expect(reversed.isRollbackCommitted, isTrue);
    expect(reversed.requiresStuckCompensationException, isFalse);

    final stuck = SplitCompensationJournal.forReleaseHold(
      legId: 'leg-1',
      idempotencyKey: 'idem-leg-1',
      amountMinor: 55000,
      rollbackSucceeded: false,
    );
    expect(stuck.isBalanced, isTrue);
    expect(stuck.isRollbackCommitted, isFalse);
    expect(stuck.requiresStuckCompensationException, isTrue);
  });

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'locks Return to Cart while compensating and unlocks on reversed commit at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var returned = false;
        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: SplitCompensationScreen(
                leg1AmountMinor: 55000,
                leg1RailLabel: 'QRIS',
                leg2DeclineReason: 'Insufficient Funds',
                leg1State: PaymentLegState.compensating,
                onReturnToCart: () => returned = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate((widget) => widget is PopScope && !widget.canPop),
          findsWidgets,
        );
        expect(find.text('Split Payment Cancelled'), findsOneWidget);
        expect(find.text('Refunding'), findsOneWidget);
        expect(find.text('Second Payment Declined'), findsOneWidget);
        expect(
          find.text(
            'Insufficient Funds. Cancelling the first payment so the customer is not charged.',
          ),
          findsOneWidget,
        );
        expect(find.text('First Payment · QRIS'), findsOneWidget);
        expect(find.text('Releasing card hold...'), findsOneWidget);
        expect(find.text('Releasing Payment...'), findsOneWidget);
        for (final banned in const <String>[
          'Saga',
          'RELEASE_HOLD',
          'HELD -> COMPENSATING -> REVERSED',
          'Rollback Commit',
          'Leg 1',
          'Leg 2',
        ]) {
          expect(find.textContaining(banned), findsNothing);
        }

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: SplitCompensationScreen(
                leg1AmountMinor: 55000,
                leg1RailLabel: 'QRIS',
                leg2DeclineReason: 'Insufficient Funds',
                leg1State: PaymentLegState.reversed,
                onReturnToCart: () => returned = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Refunded'), findsOneWidget);
        expect(
          find.text('Insufficient Funds. The first payment hold has been released.'),
          findsOneWidget,
        );
        expect(find.text('Hold released'), findsOneWidget);
        expect(find.text('Return to Cart'), findsOneWidget);

        final returnBtn = find.byKey(const ValueKey<String>('comp-return-to-cart-btn'));
        await tester.ensureVisible(returnBtn);
        await tester.pumpAndSettle();
        await tester.tap(returnBtn);
        await tester.pumpAndSettle();
        expect(returned, isTrue);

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

  testWidgets('shows cashier-friendly copy when compensation fails and keeps pop locked', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const Scaffold(
          body: SplitCompensationScreen(
            leg1AmountMinor: 55000,
            leg1RailLabel: 'EDC Card',
            leg2DeclineReason: 'Card Declined',
            leg1State: PaymentLegState.compensating,
            isCompensationFailed: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byWidgetPredicate((widget) => widget is PopScope && !widget.canPop), findsWidgets);
    expect(find.text('Needs Review'), findsOneWidget);
    expect(find.text('Second Payment Declined'), findsOneWidget);
    expect(
      find.text(
        'Card Declined. Could not cancel automatically. Please ask a supervisor to review.',
      ),
      findsOneWidget,
    );
    expect(find.text('First Payment · EDC Card'), findsOneWidget);
    expect(find.text('Unable to release hold automatically'), findsOneWidget);
    expect(find.text('Releasing Payment...'), findsOneWidget);
  });
}
