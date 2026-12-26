import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/features/pos_register/application/staging_chaos_tap_detector.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/cashier_session_popover.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
            theme: AegisTheme.light,
            home: Scaffold(
              body: CashierSessionPopover(
                anchorRect: const Rect.fromLTWH(16, 12, 220, 48),
                operatorName: 'Putu Wijaya',
                operatorRole: 'Cashier',
                shiftLabel: 'Morning',
                shiftStartedTimeLabel: '08:00',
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
        expect(find.text('3 open'), findsOneWidget);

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
}
