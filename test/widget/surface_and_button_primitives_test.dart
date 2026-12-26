import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_destructive_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AegisTheme.light,
    home: Scaffold(
      backgroundColor: AegisColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(padding: const EdgeInsets.all(AegisSpacing.lg), child: child),
      ),
    ),
  );
}

void main() {
  group('AegisSurfaceCard & AegisInsetContainer', () {
    testWidgets('AegisSurfaceCard renders flat white card with zero tint/elevation', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const AegisSurfaceCard(child: Text('Static Card Content'))));

      final material = tester.widget<Material>(
        find.descendant(of: find.byType(AegisSurfaceCard), matching: find.byType(Material)),
      );
      expect(material.color, AegisColors.surfaceContainer);
      expect(material.surfaceTintColor, Colors.transparent);
      expect(material.elevation, 0);
      expect(find.text('Static Card Content'), findsOneWidget);
    });

    testWidgets('AegisSurfaceCard interactive variant handles tap and button semantics', (
      tester,
    ) async {
      var tapped = 0;
      await tester.pumpWidget(
        _wrap(
          AegisSurfaceCard(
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

    testWidgets('AegisInsetContainer renders surfaceSubtle with optional border', (tester) async {
      await tester.pumpWidget(
        _wrap(const AegisInsetContainer(hasBorder: true, child: Text('Float Summary'))),
      );

      final container = tester.widget<Container>(find.byType(Container).first);
      final decoration = container.decoration as BoxDecoration?;
      expect(decoration?.color, AegisColors.surfaceSubtle);
      expect(decoration?.border, isNotNull);
      expect(find.text('Float Summary'), findsOneWidget);
    });
  });

  group('AegisPrimaryButton', () {
    testWidgets('enforces minHeight >= 52dp and coalesces rapid taps for 750ms', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(AegisPrimaryButton(label: 'Charge Rp 50.000', onPressed: () => taps++)),
      );

      final size = tester.getSize(find.byType(AegisPrimaryButton));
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
              AegisPrimaryButton(label: 'Disabled', isEnabled: false, onPressed: () => taps++),
              const SizedBox(height: AegisSpacing.sm),
              AegisPrimaryButton(label: 'Loading', isLoading: true, onPressed: () => taps++),
              const SizedBox(height: AegisSpacing.sm),
              AegisPrimaryButton(label: 'Locked', isLocked: true, onPressed: () => taps++),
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
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    });
  });

  group('AegisSecondaryButton & AegisDestructiveButton', () {
    testWidgets('AegisSecondaryButton supports enabled and locked states', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              AegisSecondaryButton(label: 'Hold Order', onPressed: () => taps++),
              const SizedBox(height: AegisSpacing.sm),
              AegisSecondaryButton(label: 'Void Locked', isLocked: true, onPressed: () => taps++),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Hold Order'));
      await tester.tap(find.text('Void Locked'), warnIfMissed: false);
      await tester.pump();
      expect(taps, 1);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    });

    testWidgets('AegisDestructiveButton renders all 4 variants with #FFFFFF on #FF3B30', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              AegisDestructiveButton(label: 'Void Solid', onPressed: () => taps++),
              const SizedBox(height: AegisSpacing.sm),
              AegisDestructiveButton(
                label: 'Void Outlined',
                variant: AegisDestructiveVariant.outlined,
                onPressed: () => taps++,
              ),
              const SizedBox(height: AegisSpacing.sm),
              AegisDestructiveButton(
                label: 'Void Tonal',
                variant: AegisDestructiveVariant.tonal,
                onPressed: () => taps++,
              ),
              const SizedBox(height: AegisSpacing.sm),
              AegisDestructiveButton(
                label: 'Void Text',
                variant: AegisDestructiveVariant.textOnly,
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      );

      final solidText = tester.widget<Text>(find.text('Void Solid'));
      expect(solidText.style?.color, AegisColors.onError);

      await tester.tap(find.text('Void Solid'));
      await tester.tap(find.text('Void Outlined'));
      await tester.tap(find.text('Void Tonal'));
      await tester.tap(find.text('Void Text'));
      await tester.pump();
      expect(taps, 4);
    });
  });
}
