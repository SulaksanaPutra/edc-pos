import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/ui/primitives/smooth_step_switcher.dart';

void main() {
  testWidgets('SmoothStepSwitcher exits previous step completely before entering next step', (
    tester,
  ) async {
    var showSecond = false;
    StateSetter? setHostState;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return SmoothStepSwitcher(
                child: showSecond
                    ? const SizedBox(
                        key: ValueKey<String>('step-b'),
                        width: 240,
                        height: 300,
                      )
                    : const SizedBox(
                        key: ValueKey<String>('step-a'),
                        width: 240,
                        height: 100,
                      ),
              );
            },
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(SmoothStepSwitcher)).height, 100);

    setHostState?.call(() => showSecond = true);
    await tester.pump();

    for (var ms = 0; ms <= 220; ms += 11) {
      if (ms > 0) {
        await tester.pump(const Duration(milliseconds: 11));
      }
      final stepAFade = find.ancestor(
        of: find.byKey(const ValueKey<String>('step-a')),
        matching: find.byType(FadeTransition),
      );
      final stepBFade = find.ancestor(
        of: find.byKey(const ValueKey<String>('step-b')),
        matching: find.byType(FadeTransition),
      );
      final opacityA = stepAFade.evaluate().isEmpty
          ? 0.0
          : tester.widget<FadeTransition>(stepAFade.first).opacity.value;
      final opacityB = stepBFade.evaluate().isEmpty
          ? 0.0
          : tester.widget<FadeTransition>(stepBFade.first).opacity.value;
      expect(
        opacityA == 0.0 || opacityB == 0.0,
        isTrue,
        reason: 'At ${ms}ms both steps overlapped: opacityA=$opacityA, opacityB=$opacityB',
      );
    }

    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(SmoothStepSwitcher)).height, 300);
  });
}
