import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/destructive_button.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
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
  group('SurfaceCard & InsetContainer', () {
    testWidgets('SurfaceCard renders flat white card with zero tint/elevation', (tester) async {
      await tester.pumpWidget(_wrap(const SurfaceCard(child: Text('Static Card Content'))));

      final material = tester.widget<Material>(
        find.descendant(of: find.byType(SurfaceCard), matching: find.byType(Material)),
      );
      expect(material.color, PosColors.surfaceContainer);
      expect(material.surfaceTintColor, Colors.transparent);
      expect(material.elevation, 0);
      expect(find.text('Static Card Content'), findsOneWidget);
    });

    testWidgets('SurfaceCard interactive variant handles tap and button semantics', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        _wrap(
          SurfaceCard(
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

    testWidgets('InsetContainer renders surfaceSubtle with optional border', (tester) async {
      await tester.pumpWidget(
        _wrap(const InsetContainer(hasBorder: true, child: Text('Float Summary'))),
      );

      final container = tester.widget<Container>(find.byType(Container).first);
      final decoration = container.decoration as BoxDecoration?;
      expect(decoration?.color, PosColors.surfaceSubtle);
      expect(decoration?.border, isNotNull);
      expect(find.text('Float Summary'), findsOneWidget);
    });
  });

  group('PrimaryButton', () {
    testWidgets('enforces minHeight >= 52dp and coalesces rapid taps for 750ms', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(PrimaryButton(label: 'Charge Rp 50.000', onPressed: () => taps++)),
      );

      final size = tester.getSize(find.byType(PrimaryButton));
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
              PrimaryButton(label: 'Disabled', isEnabled: false, onPressed: () => taps++),
              const SizedBox(height: Spacing.sm),
              PrimaryButton(label: 'Loading', isLoading: true, onPressed: () => taps++),
              const SizedBox(height: Spacing.sm),
              PrimaryButton(label: 'Locked', isLocked: true, onPressed: () => taps++),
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

  group('SecondaryButton & DestructiveButton', () {
    testWidgets('SecondaryButton supports enabled and locked states', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              SecondaryButton(label: 'Hold Order', onPressed: () => taps++),
              const SizedBox(height: Spacing.sm),
              SecondaryButton(label: 'Void Locked', isLocked: true, onPressed: () => taps++),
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

    testWidgets('DestructiveButton renders all 4 variants with #FFFFFF on #FF3B30', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              DestructiveButton(label: 'Void Solid', onPressed: () => taps++),
              const SizedBox(height: Spacing.sm),
              DestructiveButton(
                label: 'Void Outlined',
                variant: DestructiveVariant.outlined,
                onPressed: () => taps++,
              ),
              const SizedBox(height: Spacing.sm),
              DestructiveButton(
                label: 'Void Tonal',
                variant: DestructiveVariant.tonal,
                onPressed: () => taps++,
              ),
              const SizedBox(height: Spacing.sm),
              DestructiveButton(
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
