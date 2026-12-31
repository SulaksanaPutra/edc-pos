import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/utils/date_time_formatter.dart';
import 'package:pos/features/payment_execution/application/qris_cancel_status.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:pos/features/payment_execution/presentation/screens/dynamic_qris_execution_screen.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  test('QrisExpiryGuard enforces 5-min TTL, 5s debounce, and 60s late-webhook grace', () {
    expect(QrisExpiryGuard.remainingTtlMs(startedMonotonicMs: 1000, nowMonotonicMs: 61000), 240000);
    expect(DateTimeFormatter.formatMinutesSeconds(240000), '04:00');
    expect(DateTimeFormatter.formatMinutesSeconds(59500), '01:00');
    expect(QrisExpiryGuard.isExpired(startedMonotonicMs: 1000, nowMonotonicMs: 301000), isTrue);
    expect(
      QrisExpiryGuard.canManualPoll(lastPollMonotonicMs: 10000, nowMonotonicMs: 14999),
      isFalse,
    );
    expect(
      QrisExpiryGuard.canManualPoll(lastPollMonotonicMs: 10000, nowMonotonicMs: 15000),
      isTrue,
    );
    expect(
      QrisExpiryGuard.shouldRecordLateQrisException(
        expiredAtMonotonicMs: 301000,
        webhookMonotonicMs: 316000,
        isTerminalExpired: true,
      ),
      isTrue,
    );
    expect(
      QrisExpiryGuard.shouldRecordLateQrisException(
        expiredAtMonotonicMs: 301000,
        webhookMonotonicMs: 370000,
        isTerminalExpired: true,
      ),
      isFalse,
    );
  });

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders active QRIS canvas, 00:00 expiry mask, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
          disableAnimations: true,
        );
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var polled = false;
        const testQrPayload =
            '00020101021226610014ID.CO.QRIS.WWW01189360091430000000010210TESTINTENT0303UMI52045812530336054550005802ID5903POS6008Denpasar6304A1B2';
        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: DynamicQrisExecutionScreen(
                amountMinor: 55000,
                remainingTtlMs: 240000,
                canCheckStatus: true,
                qrPayload: testQrPayload,
                gatewayIntentId: 'qris-test-001',
                onCheckStatus: () => polled = true,
                onCancel: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Expires 04:00'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('qris-intent-id-text')), findsNothing);
        expect(find.textContaining('Intent:'), findsNothing);
        for (final rail in const <String>['GoPay', 'OVO', 'Dana', 'ShopeePay']) {
          expect(find.text(rail), findsNothing);
        }
        expect(find.byKey(const ValueKey<String>('qris-dynamic-qr-canvas')), findsOneWidget);
        final pollBtn = find.byKey(const ValueKey<String>('qris-check-status-btn'));
        await tester.ensureVisible(pollBtn);
        await tester.pumpAndSettle();
        await tester.tap(pollBtn);
        await tester.pumpAndSettle();
        expect(polled, isTrue);

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: DynamicQrisExecutionScreen(
                amountMinor: 55000,
                remainingTtlMs: 240000,
                canCheckStatus: false,
                errorMessage: 'Gateway connection refused',
                onGenerateNewQr: () {},
                onCancel: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('qris-awaiting-gateway')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('qris-gateway-error-banner')), findsOneWidget);
        expect(find.text('Payment Temporarily Unavailable'), findsOneWidget);
        expect(
          find.text('Unable to generate a QR code right now. Please try again.'),
          findsOneWidget,
        );
        expect(find.text('Try Again'), findsOneWidget);
        expect(find.text('Retry Gateway Request'), findsNothing);
        expect(find.byKey(const ValueKey<String>('qris-dynamic-qr-canvas')), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: DynamicQrisExecutionScreen(
                amountMinor: 55000,
                remainingTtlMs: 0,
                canCheckStatus: false,
                qrPayload: testQrPayload,
                gatewayIntentId: 'gw-qris-9921',
                errorMessage: 'QRIS intent expired before settlement webhook arrived.',
                onGenerateNewQr: () {},
                onCancel: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('qris-expired-mask')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('qris-expired-banner')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('qris-gateway-error-banner')), findsNothing);
        expect(find.text('Generate a new QR code.'), findsOneWidget);
        expect(find.text('Generate New QRIS'), findsOneWidget);
        expect(find.textContaining('Intent:'), findsNothing);
        expect(find.textContaining('webhook'), findsNothing);
        expect(find.textContaining('settlement'), findsNothing);
        expect(find.textContaining('Late webhook listener'), findsNothing);
        for (final rail in const <String>['GoPay', 'OVO', 'Dana', 'ShopeePay']) {
          expect(find.text(rail), findsNothing);
        }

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

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets('an unconfirmed cancel hides the code and offers a way out at $viewport', (
      tester,
    ) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final taps = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: Scaffold(
            body: DynamicQrisExecutionScreen(
              amountMinor: 55000,
              remainingTtlMs: 240000,
              canCheckStatus: true,
              qrPayload: 'QR',
              cancelStatus: QrisCancelStatus.unconfirmed,
              onCancel: () => taps.add('cancel'),
              onLeave: () => taps.add('leave'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('qris-dynamic-qr-canvas')), findsNothing);
      expect(find.byKey(const ValueKey<String>('qris-check-status-btn')), findsNothing);
      expect(find.byKey(const ValueKey<String>('qris-cancel-unconfirmed-banner')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('qris-cancel-retry-btn')));
      await tester.tap(find.byKey(const ValueKey<String>('qris-cancel-btn')));
      expect(taps, <String>['cancel', 'leave']);
    });
  }
}
