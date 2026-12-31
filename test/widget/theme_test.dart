import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  group('PosTheme & Design Tokens', () {
    test('ThemeData disables M3 surfaceTintColor and elevation (TOK-05)', () {
      final theme = PosTheme.light;

      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, PosColors.surface);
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

    test('PosColors matches canonical Stitch hex tokens and ADR-0002', () {
      expect(PosColors.surface, const Color(0xFFF5F5F7));
      expect(PosColors.surfaceContainer, const Color(0xFFFFFFFF));
      expect(PosColors.surfaceSubtle, const Color(0xFFEFEFF4));
      expect(PosColors.onSurface, const Color(0xFF1D1D1F));
      expect(PosColors.primary, const Color(0xFF0071E3));
      expect(PosColors.error, const Color(0xFFFF3B30));
      expect(PosColors.onError, const Color(0xFFFFFFFF));
      expect(PosTheme.light.colorScheme.onError, const Color(0xFFFFFFFF));
    });

    test('PosTypography defines all 10 styles and tabular figures', () {
      expect(PosTypography.displayLg.fontSize, 36);
      expect(PosTypography.displayLg.fontFeatures, contains(const FontFeature.tabularFigures()));
      expect(PosTypography.displayLgMobile.fontSize, 28);
      expect(PosTypography.headlineLg.fontSize, 24);
      expect(PosTypography.headlineMd.fontSize, 20);
      expect(PosTypography.titleMd.fontSize, 17);
      expect(PosTypography.bodyMd.fontSize, 15);
      expect(PosTypography.labelLg.fontSize, 16);
      expect(PosTypography.labelMd.fontSize, 14);
      expect(PosTypography.labelSm.fontSize, 12);
      expect(PosTypography.monoSm.fontSize, 13);
      expect(PosTypography.monoSm.fontFeatures, contains(const FontFeature.tabularFigures()));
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
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: const Scaffold(
              body: Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(Spacing.lg),
                    child: Text('Rp 163.836', style: PosTypography.displayLg),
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
