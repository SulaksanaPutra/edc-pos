import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_destructive_button.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';

import '../unit/support/store_money_fixtures.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    builder: idrMoneyBuilder,
    theme: PosTheme.light,
    home: Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(padding: const EdgeInsets.all(Spacing.lg), child: child),
      ),
    ),
  );
}

void main() {
  group('PosSurfaceCard & PosInsetContainer', () {
    testWidgets('PosSurfaceCard renders flat white card with zero tint/elevation', (tester) async {
      await tester.pumpWidget(_wrap(const PosSurfaceCard(child: Text('Static Card Content'))));

      final material = tester.widget<Material>(
        find.descendant(of: find.byType(PosSurfaceCard), matching: find.byType(Material)),
      );
      expect(material.color, PosColors.surfaceContainer);
      expect(material.surfaceTintColor, Colors.transparent);
      expect(material.elevation, 0);
      expect(find.text('Static Card Content'), findsOneWidget);
    });

    testWidgets('PosSurfaceCard interactive variant handles tap and button semantics', (
      tester,
    ) async {
      var tapped = 0;
      await tester.pumpWidget(
        _wrap(
          PosSurfaceCard(
            semanticLabel: 'Open order',
            onTap: () => tapped++,
            child: const Text('Tap Card'),
          ),
        ),
      );

      await tester.tap(find.text('Tap Card'));
      await tester.pumpAndSettle();

      expect(tapped, 1);
      expect(find.bySemanticsLabel('Open order'), findsOneWidget);
    });

    testWidgets('PosInsetContainer renders surfaceSubtle with optional border', (tester) async {
      await tester.pumpWidget(
        _wrap(const PosInsetContainer(hasBorder: true, child: Text('Float Summary'))),
      );

      final container = tester.widget<Container>(find.byType(Container).first);
      final decoration = container.decoration as BoxDecoration?;
      expect(decoration?.color, PosColors.surfaceSubtle);
      expect(decoration?.border, isNotNull);
      expect(find.text('Float Summary'), findsOneWidget);
    });
  });

  group('PosPrimaryButton', () {
    testWidgets('enforces minHeight >= 52dp and coalesces rapid taps for 750ms', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(PosPrimaryButton(label: 'Charge Rp 50.000', onPressed: () => taps++)),
      );

      final size = tester.getSize(find.byType(PosPrimaryButton));
      expect(size.height, greaterThanOrEqualTo(52.0));

      await tester.tap(find.text('Charge Rp 50.000'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Charge Rp 50.000'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(taps, 1);

      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Charge Rp 50.000'));
      await tester.pump();
      expect(taps, 2);
    });

    testWidgets('blocks input in disabled, isLoading, and isLocked states', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              PosPrimaryButton(label: 'Disabled', isEnabled: false, onPressed: () => taps++),
              const SizedBox(height: Spacing.sm),
              PosPrimaryButton(label: 'Loading', isLoading: true, onPressed: () => taps++),
              const SizedBox(height: Spacing.sm),
              PosPrimaryButton(label: 'Locked', isLocked: true, onPressed: () => taps++),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Disabled'), warnIfMissed: false);
      await tester.tap(find.text('Loading'), warnIfMissed: false);
      await tester.tap(find.text('Locked'), warnIfMissed: false);
      await tester.pump();

      expect(taps, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byIcon(LucideIcons.lock), findsOneWidget);
    });
  });

  group('PosSecondaryButton & PosDestructiveButton', () {
    testWidgets('PosSecondaryButton supports enabled and locked states', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              PosSecondaryButton(label: 'Hold Order', onPressed: () => taps++),
              const SizedBox(height: Spacing.sm),
              PosSecondaryButton(label: 'Void Locked', isLocked: true, onPressed: () => taps++),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Hold Order'));
      await tester.tap(find.text('Void Locked'), warnIfMissed: false);
      await tester.pump();
      expect(taps, 1);
      expect(find.byIcon(LucideIcons.lock), findsOneWidget);
    });

    testWidgets('PosDestructiveButton renders all 4 variants with #FFFFFF on #FF3B30', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              PosDestructiveButton(label: 'Void Solid', onPressed: () => taps++),
              const SizedBox(height: Spacing.sm),
              PosDestructiveButton(
                label: 'Void Outlined',
                variant: DestructiveVariant.outlined,
                onPressed: () => taps++,
              ),
              const SizedBox(height: Spacing.sm),
              PosDestructiveButton(
                label: 'Void Tonal',
                variant: DestructiveVariant.tonal,
                onPressed: () => taps++,
              ),
              const SizedBox(height: Spacing.sm),
              PosDestructiveButton(
                label: 'Void Text',
                variant: DestructiveVariant.textOnly,
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      );

      final solidText = tester.widget<Text>(find.text('Void Solid'));
      expect(solidText.style?.color, PosColors.onError);

      await tester.tap(find.text('Void Solid'));
      await tester.tap(find.text('Void Outlined'));
      await tester.tap(find.text('Void Tonal'));
      await tester.tap(find.text('Void Text'));
      await tester.pump();
      expect(taps, 4);
    });
  });
}
