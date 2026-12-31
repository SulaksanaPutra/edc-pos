import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/features/payment_execution/application/edc_cancel_status.dart';
import 'package:pos/features/payment_execution/application/edc_card_phase.dart';
import 'package:pos/features/payment_execution/application/edc_card_velocity_guard.dart';
import 'package:pos/features/payment_execution/presentation/screens/edc_card_execution_screen.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  test('EdcCardVelocityGuard enforces >3 attempts per 60s monotonic window', () {
    final guard = EdcCardVelocityGuard();
    expect(guard.tryRecordAttempt(1000), isTrue);
    expect(guard.tryRecordAttempt(10000), isTrue);
    expect(guard.tryRecordAttempt(20000), isTrue);
    expect(guard.isVelocityLocked(25000), isTrue);
    expect(guard.tryRecordAttempt(25000), isFalse);
    expect(guard.remainingLockMs(25000), 36000);
    expect(guard.isVelocityLocked(61000), isFalse);
    expect(guard.tryRecordAttempt(61000), isTrue);
  });

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'hard-locks during readingChip and supports idempotent retry on cardRemovedEarly at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: EdcCardExecutionScreen(
                amountMinor: 111000,
                phase: EdcCardPhase.readingChip,
                idempotencyKey: '0195a3f1-0000-7000-8000-000000000060',
                onCancel: () {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byWidgetPredicate((widget) => widget is PopScope && !widget.canPop),
          findsWidgets,
        );

        String? retriedKey;
        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: EdcCardExecutionScreen(
                amountMinor: 111000,
                phase: EdcCardPhase.cardRemovedEarly,
                idempotencyKey: '0195a3f1-0000-7000-8000-000000000060',
                onRetryWithIdempotencyKey: (key) => retriedKey = key,
                onCancel: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('edc-fault-banner')), findsNothing);
        expect(find.text('Re-insert or tap the card to try again.'), findsOneWidget);
        expect(find.textContaining('idempotency key'), findsNothing);
        expect(find.textContaining('0195a3f1-0000-7000-8000-000000000060'), findsNothing);
        final retryBtn = find.byKey(const ValueKey<String>('edc-idempotent-retry-btn'));
        await tester.ensureVisible(retryBtn);
        await tester.pumpAndSettle();
        await tester.tap(retryBtn);
        await tester.pumpAndSettle();
        expect(retriedKey, '0195a3f1-0000-7000-8000-000000000060');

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

  testWidgets('hides duplicate banner and internal jargon/codes across phases', (tester) async {
    const rawKey = '0195a3f1-0000-7000-8000-000000000099';

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const Scaffold(
          body: EdcCardExecutionScreen(
            amountMinor: 111000,
            phase: EdcCardPhase.authorizing,
            idempotencyKey: rawKey,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Processing payment. Please wait.'), findsOneWidget);
    expect(find.textContaining('acquirer host'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const Scaffold(
          body: EdcCardExecutionScreen(
            amountMinor: 111000,
            phase: EdcCardPhase.multiCardCollision,
            idempotencyKey: rawKey,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tap only one card at a time.'), findsOneWidget);
    expect(find.textContaining('same key'), findsNothing);
    expect(find.byKey(const ValueKey<String>('edc-fault-banner')), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const Scaffold(
          body: EdcCardExecutionScreen(
            amountMinor: 111000,
            phase: EdcCardPhase.cardRemovedEarly,
            idempotencyKey: rawKey,
            terminalErrorMessage: 'Early chip pull detected (EMV-69). Please re-insert card.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('edc-fault-banner')), findsNothing);
    expect(find.textContaining('EMV-69'), findsNothing);
    expect(find.textContaining(rawKey), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const Scaffold(
          body: EdcCardExecutionScreen(
            amountMinor: 111000,
            phase: EdcCardPhase.waitingForCard,
            idempotencyKey: rawKey,
            terminalErrorMessage: 'EDC terminal is disconnected (HAL-04).',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('edc-fault-banner')), findsNothing);
    expect(find.text('Waiting for Card'), findsNothing);
    expect(find.text('EDC Terminal Attention Required'), findsOneWidget);
    expect(find.text('EDC terminal is disconnected.'), findsOneWidget);
    expect(find.textContaining('HAL-04'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const Scaffold(
          body: EdcCardExecutionScreen(
            amountMinor: 111000,
            phase: EdcCardPhase.waitingForCard,
            idempotencyKey: rawKey,
            terminalErrorMessage: 'DECLINED: INSUFFICIENT FUNDS',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('edc-fault-banner')), findsNothing);
    expect(find.text('Waiting for Card'), findsNothing);
    expect(find.text('Card Payment Declined'), findsOneWidget);
    expect(find.text('Please try another card or payment method.'), findsOneWidget);
    expect(find.textContaining('INSUFFICIENT'), findsNothing);
  });

  for (final (status, title, buttons) in <(EdcCancelStatus, String, List<String>)>[
    (EdcCancelStatus.cancelling, 'Cancelling Payment', <String>['edc-cancel-btn']),
    (
      EdcCancelStatus.unconfirmed,
      'Cancel Not Confirmed',
      <String>['edc-cancel-again-btn', 'edc-leave-btn'],
    ),
    (EdcCancelStatus.charged, 'Card Was Charged', <String>['edc-leave-btn']),
  ]) {
    testWidgets('shows what happened when the cancel is ${status.name}', (tester) async {
      var cancels = 0;
      var leaves = 0;
      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: Scaffold(
            body: EdcCardExecutionScreen(
              amountMinor: 133200,
              phase: EdcCardPhase.waitingForCard,
              idempotencyKey: 'key-1',
              cancelStatus: status,
              onRetryWithIdempotencyKey: (_) {},
              onCancel: () => cancels++,
              onLeave: () => leaves++,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(title), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('edc-idempotent-retry-btn')), findsNothing);
      for (final key in buttons) {
        await tester.tap(find.byKey(ValueKey<String>(key)));
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(cancels, status == EdcCancelStatus.unconfirmed ? 1 : 0);
      expect(leaves, status == EdcCancelStatus.cancelling ? 0 : 1);
    });
  }
}
