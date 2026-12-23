import 'package:flutter/material.dart';

/// Canonical Apple HIG Modern POS color palette synchronized with Stitch
/// and docs/ui-contract.md Section 1.3.
///
/// Overrides `onError` to `#FFFFFF` for high-contrast solid destructive fills
/// (`#FF3B30`) per ADR-0002.
final class AegisColors {
  const AegisColors._();

  // Surfaces & borders
  static const Color surface = Color(0xFFF5F5F7);
  static const Color surfaceContainer = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFEFEFF4);
  static const Color outline = Color(0xFFC7C7CC);
  static const Color outlineVariant = Color(0xFFE5E5EA);

  // Ink (never pure #000000)
  static const Color onSurface = Color(0xFF1D1D1F);
  static const Color onSurfaceContainer = Color(0xFF1D1D1F);
  static const Color onSurfaceSubtle = Color(0xFF1D1D1F);
  static const Color onSurfaceVariant = Color(0xFF6E6E73);

  // Brand primary
  static const Color primary = Color(0xFF0071E3);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFECF0FF);
  static const Color onPrimaryContainer = Color(0xFF001B3F);

  // Semantic success
  static const Color success = Color(0xFF34C759);
  static const Color onSuccess = Color(0xFF052E16);
  static const Color successContainer = Color(0xFFECFDF5);
  static const Color onSuccessContainer = Color(0xFF065F46);

  // Semantic warning
  static const Color warning = Color(0xFFFF9500);
  static const Color onWarning = Color(0xFF2B1700);
  static const Color warningContainer = Color(0xFFFFF7ED);
  static const Color onWarningContainer = Color(0xFF7C2D12);

  // Semantic error (high-contrast #FFFFFF ink override on solid #FF3B30)
  static const Color error = Color(0xFFFF3B30);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFF1F0);
  static const Color onErrorContainer = Color(0xFF991B1B);

  // Overlay backdrop scrim
  static const Color scrim = Color(0x661D1D1F);
}

/// Canonical AegisTill typography scale synchronized with Stitch fonts
/// (`Alata`, `Instrument Sans`, `Source Code Pro`) and Tier 2 logical aliases
/// (`AegisDisplay`, `AegisSans`, `AegisMono`).
final class AegisTypography {
  const AegisTypography._();

  static const String displayFontFamily = 'AegisDisplay';
  static const List<String> displayFontFallback = <String>['Alata'];

  static const String sansFontFamily = 'AegisSans';
  static const List<String> sansFontFallback = <String>['Instrument Sans'];

  static const String monoFontFamily = 'AegisMono';
  static const List<String> monoFontFallback = <String>['Source Code Pro'];

  static const List<FontFeature> tabularFeatures = <FontFeature>[FontFeature.tabularFigures()];

  static const TextStyle displayLg = TextStyle(
    fontFamily: displayFontFamily,
    fontFamilyFallback: displayFontFallback,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    height: 42 / 36,
    letterSpacing: -0.5,
    color: AegisColors.onSurface,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle displayLgMobile = TextStyle(
    fontFamily: displayFontFamily,
    fontFamilyFallback: displayFontFallback,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 34 / 28,
    letterSpacing: -0.25,
    color: AegisColors.onSurface,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle headlineLg = TextStyle(
    fontFamily: displayFontFamily,
    fontFamilyFallback: displayFontFallback,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 30 / 24,
    letterSpacing: -0.2,
    color: AegisColors.onSurface,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: sansFontFamily,
    fontFamilyFallback: sansFontFallback,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 26 / 20,
    letterSpacing: -0.1,
    color: AegisColors.onSurface,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: sansFontFamily,
    fontFamilyFallback: sansFontFallback,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 22 / 17,
    letterSpacing: 0,
    color: AegisColors.onSurface,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: sansFontFamily,
    fontFamilyFallback: sansFontFallback,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 21 / 15,
    letterSpacing: 0,
    color: AegisColors.onSurface,
  );

  static const TextStyle labelLg = TextStyle(
    fontFamily: sansFontFamily,
    fontFamilyFallback: sansFontFallback,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 20 / 16,
    letterSpacing: 0,
    color: AegisColors.onSurface,
  );

  static const TextStyle labelMd = TextStyle(
    fontFamily: sansFontFamily,
    fontFamilyFallback: sansFontFallback,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 18 / 14,
    letterSpacing: 0,
    color: AegisColors.onSurface,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: sansFontFamily,
    fontFamilyFallback: sansFontFallback,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 16 / 12,
    letterSpacing: 0.2,
    color: AegisColors.onSurface,
  );

  static const TextStyle monoSm = TextStyle(
    fontFamily: monoFontFamily,
    fontFamilyFallback: monoFontFallback,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 18 / 13,
    letterSpacing: 0,
    color: AegisColors.onSurface,
    fontFeatures: tabularFeatures,
  );
}

/// Canonical 4dp half-step / 8dp grid spacing tokens and layout breakpoint.
final class AegisSpacing {
  const AegisSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double section = 24;
  static const double pageMargin = 20;
  static const double pageMarginMobile = 16;
  static const double tabletBreakpoint = 900;
}

/// Canonical corner radius tokens per docs/ui-contract.md Section 1.3.
final class AegisRadii {
  const AegisRadii._();

  static const double sm = 8;
  static const double control = 12;
  static const double card = 16;
  static const double sheet = 20;
  static const double heroCard = 24;
  static const double pill = 9999;

  static const BorderRadius smRadius = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius controlRadius = BorderRadius.all(Radius.circular(control));
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(card));
  static const BorderRadius sheetRadius = BorderRadius.all(Radius.circular(sheet));
  static const BorderRadius heroCardRadius = BorderRadius.all(Radius.circular(heroCard));
  static const BorderRadius pillRadius = BorderRadius.all(Radius.circular(pill));
}

/// Canonical motion timing tokens per docs/design/edc_pos_design_system.md.
final class AegisMotion {
  const AegisMotion._();

  static const Duration stateChange = Duration(milliseconds: 100);
  static const Duration surfaceEnter = Duration(milliseconds: 220);
  static const Duration surfaceExit = Duration(milliseconds: 150);

  static const Curve stateChangeCurve = Curves.easeOut;
  static const Curve surfaceEnterCurve = Cubic(0.2, 0, 0, 1);
  static const Curve surfaceExitCurve = Cubic(0.3, 0, 1, 1);
}
