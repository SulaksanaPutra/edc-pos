import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/features/chaos_console/presentation/screens/staging_chaos_cockpit_screen.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders Light-Mode 06A StagingChaosCockpitScreen, 15 toggles, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var resetPressed = false;
        String? toggledFault;

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: StagingChaosCockpitScreen(
                armedFaults: const <String>{'Charge Timeout'},
                fsmLogLines: const <String>['[FSM] chargeTimeout: Armed staging latch'],
                onBackToRegister: () {},
                onToggleFault: (name, {required bool armed}) => toggledFault = name,
                onClearAllFaults: () {},
                onResetSandboxDb: () => resetPressed = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('STAGING / CHAOS MODE ONLY · DISABLED IN PRODUCTION'), findsOneWidget);
        expect(find.text('Simulated test environment · No real charges'), findsOneWidget);
        expect(find.text('Simulated Faults (1/15 Active)'), findsOneWidget);
        expect(find.text('Event Log'), findsOneWidget);
        expect(find.textContaining('MOCK_HAL_V2'), findsNothing);
        expect(find.textContaining('Fault Injection Latches'), findsNothing);
        expect(find.textContaining('Sanitized FSM Telemetry Stream'), findsNothing);
        for (final fault in StagingChaosCockpitScreen.faultCatalog) {
          final desc = StagingChaosCockpitScreen.faultDescriptions[fault];
          expect(desc, isNotNull);
          expect(find.text(desc!), findsOneWidget);
        }

        final resetBtn = find.byKey(const ValueKey<String>('chaos-reset-db-btn'));
        await tester.ensureVisible(resetBtn);
        await tester.pumpAndSettle();
        await tester.tap(resetBtn);
        await tester.pumpAndSettle();
        expect(resetPressed, isTrue);

        final firstToggle = find.byKey(const ValueKey<String>('chaos-toggle-Charge Timeout'));
        await tester.ensureVisible(firstToggle);
        await tester.pumpAndSettle();
        await tester.tap(firstToggle);
        await tester.pumpAndSettle();
        expect(toggledFault, 'Charge Timeout');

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
}
