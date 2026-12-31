import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_anchored_popover.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/overlays/pos_slide_over_drawer.dart';

import '../unit/support/store_money_fixtures.dart';

const Size _tabletSize = Size(1180, 820);
const Size _mobileSize = Size(390, 844);

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _harness(Widget child) {
  return MaterialApp(
    builder: idrMoneyBuilder,
    theme: PosTheme.light,
    home: Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(child: child),
    ),
  );
}

void main() {
  group('PosModalSheet', () {
    testWidgets(
      'renders centered 480-600dp dialog at 1180x820 and closes only from the close button',
      (tester) async {
        await _setViewport(tester, _tabletSize);
        await tester.pumpWidget(
          _harness(
            Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => PosModalSheet.show<void>(
                    context: context,
                    title: 'Terminal Health',
                    child: const Text('All checks green'),
                  ),
                  child: const Text('Open Modal'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Modal'));
        await tester.pumpAndSettle();

        final material = tester.widget<Material>(
          find.descendant(of: find.byType(PosModalSheet), matching: find.byType(Material)).first,
        );
        expect(material.color, PosColors.surfaceContainer);
        expect(material.surfaceTintColor, Colors.transparent);
        expect(material.elevation, 0);

        final dialogSize = tester.getSize(
          find.descendant(of: find.byType(PosModalSheet), matching: find.byType(Material)).first,
        );
        expect(dialogSize.width, inInclusiveRange(480, 600));
        expect(find.text('All checks green'), findsOneWidget);

        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
        expect(find.text('All checks green'), findsOneWidget);

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(find.text('All checks green'), findsNothing);
      },
    );

    testWidgets('enforces PopScope and blocks backdrop dismissal when isBlocking is true', (
      tester,
    ) async {
      await _setViewport(tester, _tabletSize);
      await tester.pumpWidget(
        _harness(
          Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => PosModalSheet.show<void>(
                  context: context,
                  title: 'Unresolved Payment Found',
                  isBlocking: true,
                  child: const Text('Do not close during inquiry'),
                ),
                child: const Text('Open Blocking Modal'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Blocking Modal'));
      await tester.pumpAndSettle();

      final popScope = tester.widget<PopScope<dynamic>>(
        find.descendant(of: find.byType(PosModalSheet), matching: find.byType(PopScope)).first,
      );
      expect(popScope.canPop, isFalse);

      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Do not close during inquiry'), findsOneWidget);
    });

    testWidgets('renders bottom sheet at 390x844 mobile viewport', (tester) async {
      await _setViewport(tester, _mobileSize);
      await tester.pumpWidget(
        _harness(
          Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => PosModalSheet.show<void>(
                  context: context,
                  title: 'Mobile Sheet',
                  child: const Text('Mobile sheet content'),
                ),
                child: const Text('Open Mobile Modal'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Mobile Modal'));
      await tester.pumpAndSettle();
      expect(find.text('Mobile sheet content'), findsOneWidget);
    });
  });

  group('PosSlideOverDrawer', () {
    testWidgets('renders right-anchored 440-480dp drawer at 1180x820 and full-screen at 390x844', (
      tester,
    ) async {
      await _setViewport(tester, _tabletSize);
      await tester.pumpWidget(
        _harness(
          Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => PosSlideOverDrawer.show<void>(
                  context: context,
                  title: 'Order History',
                  child: const Text('Receipt #1001'),
                ),
                child: const Text('Open Drawer'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Drawer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final tabletSlide = tester.widget<SlideTransition>(
        find
            .ancestor(of: find.byType(PosSlideOverDrawer), matching: find.byType(SlideTransition))
            .first,
      );
      expect(tabletSlide.position.value.dx, greaterThan(0));
      await tester.pumpAndSettle();

      final drawerSize = tester.getSize(
        find.descendant(of: find.byType(PosSlideOverDrawer), matching: find.byType(Material)).first,
      );
      expect(drawerSize.width, inInclusiveRange(440, 480));
      expect(find.text('Receipt #1001'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Receipt #1001'), findsNothing);

      await _setViewport(tester, _mobileSize);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Drawer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final mobileSlide = tester.widget<SlideTransition>(
        find
            .ancestor(of: find.byType(PosSlideOverDrawer), matching: find.byType(SlideTransition))
            .first,
      );
      expect(mobileSlide.position.value.dx, greaterThan(0));
      await tester.pumpAndSettle();
      expect(find.text('Receipt #1001'), findsOneWidget);
    });
  });

  group('PosAnchoredPopover', () {
    testWidgets('renders floating popover at 1180x820 and bottom sheet at 390x844', (tester) async {
      await _setViewport(tester, _tabletSize);
      await tester.pumpWidget(
        _harness(
          Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => PosAnchoredPopover.show<void>(
                  context: context,
                  anchorRect: const Rect.fromLTWH(800, 16, 120, 40),
                  title: 'Peripheral Status',
                  child: const Text('EDC Connected'),
                ),
                child: const Text('Open Popover'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Popover'));
      await tester.pumpAndSettle();
      expect(find.text('EDC Connected'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('EDC Connected'), findsNothing);

      await _setViewport(tester, _mobileSize);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Popover'));
      await tester.pumpAndSettle();
      expect(find.text('EDC Connected'), findsOneWidget);
    });
  });
}
