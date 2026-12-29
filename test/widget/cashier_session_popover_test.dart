import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/anchored_popover.dart';
import 'package:pos/features/pos_register/application/staging_chaos_tap_detector.dart';
import 'package:pos/features/pos_register/presentation/widgets/cashier_session_popover.dart';

final class _SteppableClock implements DualClock {
  int _mono = 1000;

  void advance(int ms) => _mono += ms;

  @override
  int get monotonicMs => _mono;

  @override
  int get serverSyncedMs => 1700000000000 + _mono;
  @override
  int get clockDriftMs => 0;
  @override
  void syncServerTime(int serverEpochMs) {}
}

void main() {
  test('StagingChaosTapDetector triggers on 5 taps within 2000ms only when enabled', () {
    final clock = _SteppableClock();
    final prodDetector = StagingChaosTapDetector(clock: clock);
    for (var i = 0; i < 6; i++) {
      expect(prodDetector.recordTap(), isFalse);
      clock.advance(100);
    }

    final stagingDetector = StagingChaosTapDetector(clock: clock, isChaosEnabled: true);
    for (var i = 0; i < 4; i++) {
      expect(stagingDetector.recordTap(), isFalse);
      clock.advance(300);
    }
    expect(stagingDetector.recordTap(), isTrue);

    // Slow taps exceeding 2000ms window do not trigger
    for (var i = 0; i < 4; i++) {
      expect(stagingDetector.recordTap(), isFalse);
      clock.advance(700);
    }
    expect(stagingDetector.recordTap(), isFalse);
  });

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders CashierSessionPopover actions, exception badge, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var locked = false;
        var diag = false;
        var sup = false;
        var chaos = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: PosTheme.light,
            home: Scaffold(
              body: CashierSessionPopover(
                anchorRect: const Rect.fromLTWH(16, 12, 220, 48),
                operatorName: 'Putu Wijaya',
                operatorRole: 'CASHIER',
                shiftLabel: 'Morning',
                shiftStartedTimeLabel: '08:00',
                uptimeLabel: '2h 14m',
                openingFloatMinor: 500000,
                exceptionCount: 3,
                enableChaosEntry: true,
                onLockTerminal: () => locked = true,
                onOpenDiagnostics: () => diag = true,
                onOpenSupervisorConsole: () => sup = true,
                onOpenChaosConsole: () => chaos = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('PW'), findsOneWidget);
        expect(find.text('Putu Wijaya'), findsOneWidget);
        expect(find.text('Cashier · 2h 14m uptime'), findsOneWidget);
        expect(find.text('3 open'), findsOneWidget);
        expect(find.text('Lock / Switch Cashier'), findsOneWidget);
        expect(find.text('Supervisor & EOD'), findsOneWidget);
        expect(find.text('System Diagnostics'), findsOneWidget);
        expect(find.text('Chaos Fault Console'), findsOneWidget);
        expect(find.text('STAGING'), findsNothing);
        expect(find.byKey(const ValueKey<String>('session-chaos-staging-badge')), findsNothing);
        expect(find.text('Ready'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('session-diagnostics-status-badge')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey<String>('session-status-system')), findsNothing);
        expect(find.byKey(const ValueKey<String>('session-status-edc')), findsNothing);
        expect(find.byKey(const ValueKey<String>('session-status-printer')), findsNothing);

        for (final label in const <String>[
          'Lock / Switch Cashier',
          'Supervisor & EOD',
          'System Diagnostics',
          'Chaos Fault Console',
        ]) {
          final textWidget = tester.widget<Text>(find.text(label));
          expect(textWidget.maxLines, 1);
          expect(textWidget.overflow, TextOverflow.ellipsis);
        }

        // Header divider + profile card divider + staging section divider.
        expect(find.byType(Divider), findsNWidgets(3));

        await tester.tap(find.byKey(const ValueKey<String>('session-action-lock')));
        await tester.tap(find.byKey(const ValueKey<String>('session-action-diagnostics')));
        await tester.tap(find.byKey(const ValueKey<String>('session-action-supervisor')));
        await tester.tap(find.byKey(const ValueKey<String>('session-action-chaos')));
        await tester.pumpAndSettle();

        expect(locked, isTrue);
        expect(diag, isTrue);
        expect(sup, isTrue);
        expect(chaos, isTrue);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  testWidgets('hides Chaos Fault Console and staging divider when enableChaosEntry is false', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: PosTheme.light,
        home: Scaffold(
          body: CashierSessionPopover(
            anchorRect: const Rect.fromLTWH(16, 12, 220, 48),
            operatorName: 'Putu Wijaya',
            operatorRole: 'CASHIER',
            shiftLabel: 'Morning',
            shiftStartedTimeLabel: '08:00',
            openingFloatMinor: 500000,
            onLockTerminal: () {},
            onOpenDiagnostics: () {},
            onOpenSupervisorConsole: () {},
            onOpenChaosConsole: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('session-action-chaos')), findsNothing);
    expect(find.text('Chaos Fault Console'), findsNothing);
    expect(find.text('STAGING'), findsNothing);
    // Header divider + profile card divider only.
    expect(find.byType(Divider), findsNWidgets(2));
  });

  testWidgets(
    'presented CashierSessionPopover ignores bounce taps during open, keeps open on interior taps, and dismisses on settled outside tap',
    (tester) async {
      tester.view.physicalSize = const Size(1180, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: PosTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextButton(
                    onPressed: () {
                      AnchoredPopover.present<void>(
                        context: context,
                        closeSemanticLabel: 'Close session menu',
                        builder: (dialogContext) => CashierSessionPopover(
                          anchorRect: const Rect.fromLTWH(20, 16, 200, 48),
                          operatorName: 'Ayu Pratiwi',
                          operatorRole: 'CASHIER',
                          shiftLabel: '#1',
                          shiftStartedTimeLabel: 'Boot',
                          uptimeLabel: '2h 14m',
                          openingFloatMinor: 1500000,
                          exceptionCount: 2,
                          enableChaosEntry: true,
                          onClose: () => Navigator.of(dialogContext).pop(),
                          onLockTerminal: () => Navigator.of(dialogContext).pop(),
                          onOpenDiagnostics: () => Navigator.of(dialogContext).pop(),
                          onOpenSupervisorConsole: () => Navigator.of(dialogContext).pop(),
                          onOpenChaosConsole: () => Navigator.of(dialogContext).pop(),
                        ),
                      );
                    },
                    child: const Text('Open Session'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      // Open popover and simulate a rapid bounce tap outside during the entrance animation.
      await tester.tap(find.text('Open Session'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Cashier Session'), findsOneWidget);

      await tester.tapAt(const Offset(900, 400));
      await tester.pumpAndSettle();
      expect(find.text('Cashier Session'), findsOneWidget);

      // Tapping non-interactive interior regions (header title, operator profile) must not dismiss.
      await tester.tap(find.text('Cashier Session'));
      await tester.pumpAndSettle();
      expect(find.text('Cashier Session'), findsOneWidget);

      await tester.tap(find.text('Ayu Pratiwi'));
      await tester.pumpAndSettle();
      expect(find.text('Cashier Session'), findsOneWidget);

      await tester.tap(find.text('Opening Float'));
      await tester.pumpAndSettle();
      expect(find.text('Cashier Session'), findsOneWidget);

      // Tapping outside after the popover has settled dismisses it cleanly.
      await tester.tapAt(const Offset(900, 400));
      await tester.pumpAndSettle();
      expect(find.text('Cashier Session'), findsNothing);
    },
  );
}
