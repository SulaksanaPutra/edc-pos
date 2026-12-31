import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/features/payment_execution/application/edc_card_phase.dart';
import 'package:pos/features/payment_execution/presentation/screens/edc_card_execution_screen.dart';
import 'package:pos/features/payment_execution/presentation/widgets/unknown_timeout_recovery_modal.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  for (final phase in const <EdcCardPhase>[EdcCardPhase.readingChip, EdcCardPhase.authorizing]) {
    testWidgets('UI-03: Cancel and back navigation are hard-locked during ${phase.name}', (
      tester,
    ) async {
      var cancelled = false;
      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: Scaffold(
            body: EdcCardExecutionScreen(
              amountMinor: 111000,
              phase: phase,
              idempotencyKey: '0195a3f1-0000-7000-8000-000000000103',
              onCancel: () => cancelled = true,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.byWidgetPredicate((widget) => widget is PopScope && !widget.canPop),
        findsWidgets,
      );

      final cancelBtn = find.byKey(const ValueKey<String>('edc-cancel-btn'));
      expect(cancelBtn, findsOneWidget);
      await tester.tap(cancelBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(cancelled, isFalse);
    });
  }

  testWidgets('UI-03: 03C UnknownTimeoutRecoveryModal is non-dismissible', (tester) async {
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
              attemptNumber: 1,
              maxAttempts: 5,
              retryingInSeconds: 2,
              canForceReversalInquiry: false,
              onForceReversalInquiry: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final popScope = tester.widget<PopScope>(find.byType(PopScope).first);
    expect(popScope.canPop, isFalse);
  });
}
