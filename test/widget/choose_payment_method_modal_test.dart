import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/features/payment_execution/presentation/widgets/choose_payment_method_modal.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

final class _FakeClock implements DualClock {
  int _mono = 1000;
  @override
  int get monotonicMs => _mono;
  @override
  int get serverSyncedMs => 1735000000000;
  @override
  int get clockDriftMs => 0;
  void advance(int ms) => _mono += ms;
  @override
  void syncServerTime(int serverEpochMs) {}
}

void main() {
  testWidgets(
    'enforces offline QRIS disabling, EDC disconnect gating, and 750ms single-flight guard',
    (tester) async {
      tester.view.physicalSize = const Size(1180, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final clock = _FakeClock();
      final selected = <TenderType>[];
      var splitCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: Scaffold(
            body: Center(
              child: ChoosePaymentMethodModal(
                orderNumber: '#20261201102',
                totalDueMinor: 75025,
                cashRoundingDeltaMinor: -25,
                dualClock: clock,
                isOnline: false,
                isEdcConnected: false,
                onTenderSelected: selected.add,
                onOpenSplitPayment: () => splitCalls++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('TOTAL DUE'), findsNothing);
      expect(find.text('ORDER #20261201102'), findsOneWidget);
      expect(find.text('PAX A920 Disconnected'), findsOneWidget);
      expect(find.text('Unavailable while offline'), findsNWidgets(2));
      expect(find.textContaining('Cash rounding'), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('tender-option-edc')));
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-qris')));
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-va')));
      await tester.pump();
      expect(selected, isEmpty);

      await tester.tap(find.byKey(const ValueKey<String>('tender-option-cash')));
      clock.advance(200);
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-cash')));
      await tester.pump();
      expect(selected, <TenderType>[TenderType.cash]);

      clock.advance(600);
      await tester.tap(find.byKey(const ValueKey<String>('payment-method-split-btn')));
      await tester.pump();
      expect(splitCalls, 1);

      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(posTextContrastGuideline));
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('renders cleanly at 390x844 with online rails enabled and passing WCAG checks', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final clock = _FakeClock();
    final selected = <TenderType>[];

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Center(
            child: ChoosePaymentMethodModal(
              orderNumber: '#20261201103',
              totalDueMinor: 50000,
              cashRoundingDeltaMinor: 0,
              dualClock: clock,
              onTenderSelected: selected.add,
              onOpenSplitPayment: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('TOTAL DUE'), findsNothing);
    expect(find.text('ORDER #20261201103'), findsOneWidget);
    expect(find.text('PAX A920 Ready'), findsNothing);
    expect(find.text('Instant QRIS & E-Wallet verification'), findsNothing);
    expect(find.text('Exact amount, no rounding adjustment'), findsNothing);
    await tester.tap(find.byKey(const ValueKey<String>('tender-option-qris')));
    await tester.pump();
    expect(selected, <TenderType>[TenderType.qris]);

    final semantics = tester.ensureSemantics();
    try {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(posTextContrastGuideline));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('shows offline cap disabled reason on EDC option when offline cap reached', (
    tester,
  ) async {
    final clock = _FakeClock();
    final selected = <TenderType>[];

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Center(
            child: ChoosePaymentMethodModal(
              orderNumber: '#20261201104',
              totalDueMinor: 50000,
              cashRoundingDeltaMinor: 0,
              dualClock: clock,
              isOnline: false,
              isOfflineCapReached: true,
              onTenderSelected: selected.add,
              onOpenSplitPayment: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Offline Mode · Offline Cap Reached'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('tender-option-edc')));
    await tester.pump();
    expect(selected, isEmpty);
  });
}
