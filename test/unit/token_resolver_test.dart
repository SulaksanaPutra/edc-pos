import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/tenants/tenant_resolver.dart';

double _contrast(Color a, Color b) {
  final first = a.computeLuminance() + 0.05;
  final second = b.computeLuminance() + 0.05;
  return first > second ? first / second : second / first;
}

void main() {
  tearDown(() => PosTokenResolver.activate(PosTokenResolver.defaults));

  test('a tenant can override every token group', () {
    PosTokenResolver.activate(
      const PosTokenSet(
        palette: PosPalette(primary: Color(0xFF112233), onSurface: Color(0xFF445566)),
        typography: PosTypeScale(
          sansFontFamily: 'TenantSans',
          sansFontFallback: <String>['TenantFallback'],
          titleMd: PosTypeStyle(fontSize: 20, fontWeight: FontWeight.w700, lineHeight: 30),
        ),
        spacing: PosSpacingScale(lg: 18),
        iconSizes: PosIconScale(md: 19),
        radii: PosRadiusScale(card: 30),
        motion: PosMotionScale(surfaceEnter: Duration(milliseconds: 300)),
        shadows: PosShadowScale(blurRadius: 40, popoverOpacity: 0.5),
      ),
    );

    expect(PosColors.primary, const Color(0xFF112233));
    expect(PosTypography.titleMd.fontFamily, 'TenantSans');
    expect(PosTypography.titleMd.fontFamilyFallback, <String>['TenantFallback']);
    expect(PosTypography.titleMd.fontSize, 20);
    expect(PosTypography.titleMd.fontWeight, FontWeight.w700);
    expect(PosTypography.titleMd.height, 1.5);
    expect(PosTypography.titleMd.color, const Color(0xFF445566));
    expect(Spacing.lg, 18);
    expect(PosIconSize.md, 19);
    expect(Radii.cardRadius, BorderRadius.circular(30));
    expect(Motion.surfaceEnter, const Duration(milliseconds: 300));
    expect(PosShadows.popover.single.blurRadius, 40);
    expect(PosShadows.popover.single.color.a, closeTo(0.5, 0.01));

    final theme = PosTheme.light;
    expect(theme.colorScheme.primary, const Color(0xFF112233));
    expect(theme.textTheme.titleMedium?.fontSize, 20);
    expect(
      (theme.cardTheme.shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(30),
    );
  });

  test('tokens a tenant does not override keep the default value', () {
    PosTokenResolver.activate(const PosTokenSet(spacing: PosSpacingScale(lg: 18)));

    expect(Spacing.md, 12);
    expect(PosColors.primary, const Color(0xFF0071E3));
    expect(PosTypography.bodyMd.fontSize, 15);
  });

  for (final module in TenantResolver.registeredModules) {
    test('${module.profile.id}: text stays readable on tenant surfaces', () {
      final palette = module.profile.tokens.palette;
      final pairs = <(Color, Color)>[
        (palette.onPrimary, palette.primary),
        (palette.onPrimaryContainer, palette.primaryContainer),
        (palette.primary, palette.surfaceContainer),
        for (final surface in <Color>[
          palette.surface,
          palette.surfaceContainer,
          palette.surfaceSubtle,
        ]) ...<(Color, Color)>[(palette.onSurface, surface), (palette.onSurfaceVariant, surface)],
        (palette.onSuccessContainer, palette.successContainer),
        (palette.onWarningContainer, palette.warningContainer),
        (palette.onErrorContainer, palette.errorContainer),
      ];
      for (final (foreground, background) in pairs) {
        expect(_contrast(foreground, background), greaterThanOrEqualTo(4.5));
      }
    });
  }
}
