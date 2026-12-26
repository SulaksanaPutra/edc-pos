import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AegisTheme & Design Tokens', () {
    test('ThemeData disables M3 surfaceTintColor and elevation (TOK-05)', () {
      final theme = AegisTheme.light;

      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, AegisColors.surface);
      expect(theme.cardTheme.elevation, 0);
      expect(theme.cardTheme.surfaceTintColor, Colors.transparent);
      expect(theme.dialogTheme.elevation, 0);
      expect(theme.dialogTheme.surfaceTintColor, Colors.transparent);
      expect(theme.bottomSheetTheme.elevation, 0);
      expect(theme.bottomSheetTheme.modalElevation, 0);
      expect(theme.bottomSheetTheme.surfaceTintColor, Colors.transparent);
      expect(theme.appBarTheme.elevation, 0);
      expect(theme.appBarTheme.scrolledUnderElevation, 0);
      expect(theme.appBarTheme.surfaceTintColor, Colors.transparent);
    });

    test('AegisColors matches canonical Stitch hex tokens and ADR-0002', () {
      expect(AegisColors.surface, const Color(0xFFF5F5F7));
      expect(AegisColors.surfaceContainer, const Color(0xFFFFFFFF));
      expect(AegisColors.surfaceSubtle, const Color(0xFFEFEFF4));
      expect(AegisColors.onSurface, const Color(0xFF1D1D1F));
      expect(AegisColors.primary, const Color(0xFF0071E3));
      expect(AegisColors.error, const Color(0xFFFF3B30));
      expect(AegisColors.onError, const Color(0xFFFFFFFF));
      expect(AegisTheme.light.colorScheme.onError, const Color(0xFFFFFFFF));
    });

    test('AegisTypography defines all 10 styles and tabular figures', () {
      expect(AegisTypography.displayLg.fontSize, 36);
      expect(AegisTypography.displayLg.fontFeatures, contains(const FontFeature.tabularFigures()));
      expect(AegisTypography.displayLgMobile.fontSize, 28);
      expect(AegisTypography.headlineLg.fontSize, 24);
      expect(AegisTypography.headlineMd.fontSize, 20);
      expect(AegisTypography.titleMd.fontSize, 17);
      expect(AegisTypography.bodyMd.fontSize, 15);
      expect(AegisTypography.labelLg.fontSize, 16);
      expect(AegisTypography.labelMd.fontSize, 14);
      expect(AegisTypography.labelSm.fontSize, 12);
      expect(AegisTypography.monoSm.fontSize, 13);
      expect(AegisTypography.monoSm.fontFeatures, contains(const FontFeature.tabularFigures()));
    });

    for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
      testWidgets('Smoke renders tokens at '
          '${viewport.width.toInt()}x${viewport.height.toInt()}', (WidgetTester tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AegisTheme.light,
            home: const Scaffold(
              body: Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(AegisSpacing.lg),
                    child: Text('Rp 163.836', style: AegisTypography.displayLg),
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Rp 163.836'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
