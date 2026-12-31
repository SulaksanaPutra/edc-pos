import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/features/payment_execution/application/timeout_backoff_scheduler.dart';
import 'package:pos/features/payment_execution/presentation/widgets/unknown_timeout_recovery_modal.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

final class _SteppableClock implements DualClock {
  int _mono = 10000;

  void advance(int ms) => _mono += ms;

  @override
  int get monotonicMs => _mono;
  @override
  int get serverSyncedMs => 1735000000000 + _mono;
  @override
  int get clockDriftMs => 0;
  @override
  void syncServerTime(int serverEpochMs) {}
}

void main() {
  test('TimeoutBackoffScheduler enforces 2s/4s/8s/16s monotonic backoff and gates reversal', () {
    final clock = _SteppableClock();
    final scheduler = TimeoutBackoffScheduler(clock: clock);

    expect(scheduler.currentAttempt, 1);
    expect(scheduler.maxAttempts, 5);
    expect(scheduler.canForceReversalInquiry, isFalse);
    expect(scheduler.nextRetryDelayMs, 2000);

    clock.advance(1999);
    expect(scheduler.isDueForNextInquiry, isFalse);
    clock.advance(1);
    expect(scheduler.isDueForNextInquiry, isTrue);
    expect(scheduler.recordNextAttempt(), isTrue);
    expect(scheduler.currentAttempt, 2);
    expect(scheduler.nextRetryDelayMs, 4000);

    clock.advance(4000);
    expect(scheduler.recordNextAttempt(), isTrue);
    expect(scheduler.nextRetryDelayMs, 8000);

    clock.advance(8000);
    expect(scheduler.recordNextAttempt(), isTrue);
    expect(scheduler.nextRetryDelayMs, 16000);

    clock.advance(16000);
    expect(scheduler.recordNextAttempt(), isTrue);
    expect(scheduler.currentAttempt, 5);
    expect(scheduler.canForceReversalInquiry, isTrue);
    expect(scheduler.recordNextAttempt(), isFalse);
  });

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders blocking UnknownTimeoutRecoveryModal and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var forced = false;
        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: Center(
                child: UnknownTimeoutRecoveryModal(
                  orderReference: '20261201392',
                  paymentMethodLabel: 'EDC Card',
                  amountMinor: 125000,
                  attemptNumber: 5,
                  maxAttempts: 5,
                  retryingInSeconds: 0,
                  canForceReversalInquiry: true,
                  onForceReversalInquiry: () => forced = true,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Do not charge again'), findsOneWidget);
        expect(find.text('Checking if the payment went through.'), findsOneWidget);
        expect(find.text('Still no response after 5 attempts.'), findsOneWidget);
        expect(find.text('Cancel & Check Reversal'), findsOneWidget);
        expect(find.textContaining('payment gateway'), findsNothing);
        expect(find.textContaining('gateway status'), findsNothing);
        expect(find.textContaining('inquiries exhausted'), findsNothing);
        expect(find.text('Force Reversal Inquiry'), findsNothing);
        expect(find.text('20261201392'), findsOneWidget);
        final popScope = tester.widget<PopScope>(find.byType(PopScope).first);
        expect(popScope.canPop, isFalse);

        final btn = find.byKey(const ValueKey<String>('timeout-force-reversal-btn'));
        await tester.ensureVisible(btn);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(btn);
        await tester.pump(const Duration(milliseconds: 300));
        expect(forced, isTrue);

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

  testWidgets('renders simplified checking copy and disables reversal before exhaustion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Center(
            child: UnknownTimeoutRecoveryModal(
              orderReference: '20261201392',
              paymentMethodLabel: 'EDC Card',
              amountMinor: 125000,
              attemptNumber: 2,
              maxAttempts: 5,
              retryingInSeconds: 6,
              canForceReversalInquiry: false,
              onForceReversalInquiry: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Do not charge again'), findsOneWidget);
    expect(find.text('Checking if the payment went through.'), findsOneWidget);
    expect(find.text('Checking… Attempt 2 of 5 (retry in 6s)'), findsOneWidget);
    expect(find.text('Cancel & Check Reversal'), findsOneWidget);
    expect(find.textContaining('payment gateway'), findsNothing);
    expect(find.textContaining('gateway status'), findsNothing);
    expect(find.textContaining('inquiries exhausted'), findsNothing);
    expect(find.text('Force Reversal Inquiry'), findsNothing);
  });
}
