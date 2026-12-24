import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/terminal_lockout_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
        theme: AegisTheme.light,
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
    await tester.pumpAndSettle();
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

      expect(find.text('Terminal Temporarily Locked'), findsOneWidget);
      expect(find.text('04:59'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('lockout-hero-countdown')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('scan-supervisor-override-btn')), findsNothing);

      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        semantics.dispose();
      }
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
            overrideError: 'Override QR nonce was already used (replay rejected).',
          ),
          onScan: () => scanTapped++,
        );

        expect(find.text('Terminal Hard Lockdown'), findsOneWidget);
        expect(find.text('Supervisor Override Required'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('lockout-hero-countdown')), findsNothing);
        expect(find.byKey(const ValueKey<String>('override-error-banner')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('scan-supervisor-override-btn')));
        await tester.pump();
        expect(scanTapped, 1);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  });
}
