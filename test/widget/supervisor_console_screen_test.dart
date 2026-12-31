import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/ui/layout/pos_top_status_bar.dart';
import 'package:pos/features/supervisor_console/application/supervisor_tab.dart';
import 'package:pos/features/supervisor_console/presentation/screens/supervisor_console_screen.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders SupervisorConsoleScreen, tabs, live exception count, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var selectedTab = SupervisorTab.exceptions;
        var wentBack = false;

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: SupervisorConsoleScreen(
                batchNumber: 12,
                batchSettled: false,
                openExceptionCount: 3,
                activeTab: selectedTab,
                onSelectTab: (tab) => selectedTab = tab,
                onBackToRegister: () => wentBack = true,
                tabContent: const Align(
                  alignment: Alignment.topLeft,
                  child: Text('Active Exception Queue'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PosTopStatusBar), findsOneWidget);
        expect(find.text('Exceptions (3)'), findsOneWidget);
        expect(find.text('Batch #12 · Open'), findsOneWidget);
        expect(find.text('Batch #12 · Open · 3 Exceptions'), findsNothing);

        final eodTab = find.byKey(const ValueKey<String>('supervisor-tab-endOfDay'));
        await tester.ensureVisible(eodTab);
        await tester.pumpAndSettle();
        await tester.tap(eodTab);
        await tester.pumpAndSettle();
        expect(selectedTab, SupervisorTab.endOfDay);

        final backBtn = find.byKey(const ValueKey<String>('supervisor-back-register-btn'));
        await tester.ensureVisible(backBtn);
        await tester.pumpAndSettle();
        await tester.tap(backBtn);
        await tester.pumpAndSettle();
        expect(wentBack, isTrue);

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
