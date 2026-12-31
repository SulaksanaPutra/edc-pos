import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_lockout_card.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester, {
    required Size viewport,
    required PinLockoutState state,
    required VoidCallback onScan,
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: TerminalLockoutCard(
                  state: state,
                  terminalId: 'TERM-JKT-01',
                  onScanSupervisorOverrideQr: onScan,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('TerminalLockoutCard (01D)', () {
    testWidgets('renders 5-minute hero countdown cleanly at 1180x820 with WCAG guidelines', (
      tester,
    ) async {
      await pumpCard(
        tester,
        viewport: const Size(1180, 820),
        state: const PinLockoutState(
          consecutiveFailures: 5,
          tier: PinLockoutTier.lockout5m,
          lockoutUntilMonotonicMs: 400000,
          remainingMs: 299000,
        ),
        onScan: () {},
      );

      expect(find.text('Terminal Locked'), findsOneWidget);
      expect(find.text('Too many wrong PINs. Try again in 5 minutes.'), findsOneWidget);
      expect(find.text('04:59'), findsOneWidget);
      expect(find.textContaining('monotonic'), findsNothing);
      expect(find.textContaining('Monotonic'), findsNothing);
      expect(find.byType(PosAnimatedIcon), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('lockout-hero-countdown')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('scan-supervisor-override-btn')), findsNothing);

      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(posTextContrastGuideline));
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('renders 30s cooldown with concise copy and single icon', (tester) async {
      await pumpCard(
        tester,
        viewport: const Size(1180, 820),
        state: const PinLockoutState(
          consecutiveFailures: 4,
          tier: PinLockoutTier.cooldown30s,
          lockoutUntilMonotonicMs: 130000,
          remainingMs: 28000,
        ),
        onScan: () {},
      );

      expect(find.text('Too Many Attempts'), findsOneWidget);
      expect(find.text('Try again when the timer ends.'), findsOneWidget);
      expect(find.text('00:28'), findsOneWidget);
      expect(find.textContaining('monotonic'), findsNothing);
      expect(find.textContaining('Monotonic'), findsNothing);
      expect(find.byType(PosAnimatedIcon), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('lockout-hero-countdown')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('scan-supervisor-override-btn')), findsNothing);
    });

    testWidgets(
      'renders permanent Hard Lockdown & Override QR CTA at 390x844 with WCAG guidelines',
      (tester) async {
        var scanTapped = 0;
        await pumpCard(
          tester,
          viewport: const Size(390, 844),
          state: const PinLockoutState(
            consecutiveFailures: 8,
            tier: PinLockoutTier.hardLockdown,
            overrideError: Notice(NoticeCode.overrideAlreadyUsed),
          ),
          onScan: () => scanTapped++,
        );

        expect(find.text('Terminal Locked'), findsOneWidget);
        expect(find.text('Supervisor QR required to unlock (TERM-JKT-01).'), findsOneWidget);
        expect(find.text('Supervisor Override Required'), findsNothing);
        expect(find.byKey(const ValueKey<String>('hard-lockdown-banner')), findsNothing);
        expect(find.textContaining('cryptographically signed'), findsNothing);
        expect(find.text('Scan Override QR'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('lockout-hero-countdown')), findsNothing);
        expect(find.byKey(const ValueKey<String>('override-error-banner')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('scan-supervisor-override-btn')));
        await tester.pump();
        expect(scanTapped, 1);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  });
}
