import 'package:flutter/material.dart';
import 'package:pos/core/theme/pos_palette.dart';

final class PosTypeStyle {
  const PosTypeStyle({
    required this.fontSize,
    required this.fontWeight,
    required this.lineHeight,
    this.letterSpacing = 0,
  });

  final double fontSize;
  final FontWeight fontWeight;
  final double lineHeight;
  final double letterSpacing;
}

final class PosTypeScale {
  const PosTypeScale({
    this.displayFontFamily = 'PosDisplay',
    this.displayFontFallback = const <String>['Alata'],
    this.sansFontFamily = 'PosSans',
    this.sansFontFallback = const <String>['Instrument Sans'],
    this.monoFontFamily = 'PosMono',
    this.monoFontFallback = const <String>['Source Code Pro'],
    this.displayLg = const PosTypeStyle(
      fontSize: 36,
      fontWeight: FontWeight.w700,
      lineHeight: 42,
      letterSpacing: -0.5,
    ),
    this.displayLgMobile = const PosTypeStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      lineHeight: 34,
      letterSpacing: -0.25,
    ),
    this.headlineLg = const PosTypeStyle(
      fontSize: 24,
      fontWeight: FontWeight.w600,
      lineHeight: 30,
      letterSpacing: -0.2,
    ),
    this.headlineMd = const PosTypeStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      lineHeight: 26,
      letterSpacing: -0.1,
    ),
    this.titleMd = const PosTypeStyle(fontSize: 17, fontWeight: FontWeight.w600, lineHeight: 22),
    this.bodyMd = const PosTypeStyle(fontSize: 15, fontWeight: FontWeight.w400, lineHeight: 21),
    this.labelLg = const PosTypeStyle(fontSize: 16, fontWeight: FontWeight.w600, lineHeight: 20),
    this.labelMd = const PosTypeStyle(fontSize: 14, fontWeight: FontWeight.w500, lineHeight: 18),
    this.labelSm = const PosTypeStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      lineHeight: 16,
      letterSpacing: 0.2,
    ),
    this.overline = const PosTypeStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      lineHeight: 14,
      letterSpacing: 0.6,
    ),
    this.monoSm = const PosTypeStyle(fontSize: 13, fontWeight: FontWeight.w500, lineHeight: 18),
  });

  final String displayFontFamily;
  final List<String> displayFontFallback;
  final String sansFontFamily;
  final List<String> sansFontFallback;
  final String monoFontFamily;
  final List<String> monoFontFallback;
  final PosTypeStyle displayLg;
  final PosTypeStyle displayLgMobile;
  final PosTypeStyle headlineLg;
  final PosTypeStyle headlineMd;
  final PosTypeStyle titleMd;
  final PosTypeStyle bodyMd;
  final PosTypeStyle labelLg;
  final PosTypeStyle labelMd;
  final PosTypeStyle labelSm;
  final PosTypeStyle overline;
  final PosTypeStyle monoSm;
}

final class PosSpacingScale {
  const PosSpacingScale({
    this.xxs = 2,
    this.xs = 4,
    this.sm = 8,
    this.md = 12,
    this.lg = 16,
    this.xl = 20,
    this.section = 24,
    this.pageMargin = 20,
    this.pageMarginMobile = 16,
    this.tabletBreakpoint = 900,
  });

  final double xxs;
  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double section;
  final double pageMargin;
  final double pageMarginMobile;
  final double tabletBreakpoint;
}

final class PosIconScale {
  const PosIconScale({
    this.xs = 14,
    this.sm = 16,
    this.md = 18,
    this.lg = 20,
    this.xl = 24,
    this.xxl = 32,
    this.hero = 48,
  });

  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double xxl;
  final double hero;
}

final class PosRadiusScale {
  const PosRadiusScale({
    this.sm = 8,
    this.control = 12,
    this.card = 16,
    this.sheet = 20,
    this.heroCard = 24,
    this.panel = 0,
    this.pill = 9999,
  });

  final double sm;
  final double control;
  final double card;
  final double sheet;
  final double heroCard;
  final double panel;
  final double pill;
}

final class PosMotionScale {
  const PosMotionScale({
    this.stateChange = const Duration(milliseconds: 100),
    this.surfaceEnter = const Duration(milliseconds: 220),
    this.surfaceExit = const Duration(milliseconds: 150),
    this.drawerEnter = const Duration(milliseconds: 320),
    this.drawerExit = const Duration(milliseconds: 280),
    this.rowFlash = const Duration(milliseconds: 420),
    this.stateChangeCurve = Curves.easeOut,
    this.surfaceEnterCurve = const Cubic(0.2, 0, 0, 1),
    this.surfaceExitCurve = const Cubic(0.3, 0, 1, 1),
    this.drawerExitCurve = Curves.easeInOutCubic,
  });

  final Duration stateChange;
  final Duration surfaceEnter;
  final Duration surfaceExit;
  final Duration drawerEnter;
  final Duration drawerExit;
  final Duration rowFlash;
  final Curve stateChangeCurve;
  final Curve surfaceEnterCurve;
  final Curve surfaceExitCurve;
  final Curve drawerExitCurve;
}

final class PosShadowScale {
  const PosShadowScale({
    this.blurRadius = 24,
    this.offset = const Offset(0, 8),
    this.popoverOpacity = 0.08,
    this.selectMenuOpacity = 0.1,
  });

  final double blurRadius;
  final Offset offset;
  final double popoverOpacity;
  final double selectMenuOpacity;
}

final class PosTokenSet {
  const PosTokenSet({
    this.palette = const PosPalette(),
    this.typography = const PosTypeScale(),
    this.spacing = const PosSpacingScale(),
    this.iconSizes = const PosIconScale(),
    this.radii = const PosRadiusScale(),
    this.motion = const PosMotionScale(),
    this.shadows = const PosShadowScale(),
  });

  final PosPalette palette;
  final PosTypeScale typography;
  final PosSpacingScale spacing;
  final PosIconScale iconSizes;
  final PosRadiusScale radii;
  final PosMotionScale motion;
  final PosShadowScale shadows;
}

abstract final class PosTokenResolver {
  static const PosTokenSet defaults = PosTokenSet();
  static PosTokenSet _active = defaults;
  static _ResolvedTextStyles _textStyles = _ResolvedTextStyles(defaults);

  static PosTokenSet get active => _active;

  static void activate(PosTokenSet tokens) {
    _active = tokens;
    _textStyles = _ResolvedTextStyles(tokens);
  }
}

final class _ResolvedTextStyles {
  _ResolvedTextStyles(PosTokenSet tokens)
    : displayLg = _resolve(
        tokens,
        tokens.typography.displayLg,
        tokens.typography.displayFontFamily,
        tokens.typography.displayFontFallback,
        tabular: true,
      ),
      displayLgMobile = _resolve(
        tokens,
        tokens.typography.displayLgMobile,
        tokens.typography.displayFontFamily,
        tokens.typography.displayFontFallback,
        tabular: true,
      ),
      headlineLg = _resolve(
        tokens,
        tokens.typography.headlineLg,
        tokens.typography.displayFontFamily,
        tokens.typography.displayFontFallback,
      ),
      headlineMd = _resolve(
        tokens,
        tokens.typography.headlineMd,
        tokens.typography.sansFontFamily,
        tokens.typography.sansFontFallback,
      ),
      titleMd = _resolve(
        tokens,
        tokens.typography.titleMd,
        tokens.typography.sansFontFamily,
        tokens.typography.sansFontFallback,
      ),
      bodyMd = _resolve(
        tokens,
        tokens.typography.bodyMd,
        tokens.typography.sansFontFamily,
        tokens.typography.sansFontFallback,
      ),
      labelLg = _resolve(
        tokens,
        tokens.typography.labelLg,
        tokens.typography.sansFontFamily,
        tokens.typography.sansFontFallback,
      ),
      labelMd = _resolve(
        tokens,
        tokens.typography.labelMd,
        tokens.typography.sansFontFamily,
        tokens.typography.sansFontFallback,
      ),
      labelSm = _resolve(
        tokens,
        tokens.typography.labelSm,
        tokens.typography.sansFontFamily,
        tokens.typography.sansFontFallback,
      ),
      overline = _resolve(
        tokens,
        tokens.typography.overline,
        tokens.typography.sansFontFamily,
        tokens.typography.sansFontFallback,
        color: tokens.palette.onSurfaceVariant,
      ),
      monoSm = _resolve(
        tokens,
        tokens.typography.monoSm,
        tokens.typography.monoFontFamily,
        tokens.typography.monoFontFallback,
        tabular: true,
      );

  final TextStyle displayLg;
  final TextStyle displayLgMobile;
  final TextStyle headlineLg;
  final TextStyle headlineMd;
  final TextStyle titleMd;
  final TextStyle bodyMd;
  final TextStyle labelLg;
  final TextStyle labelMd;
  final TextStyle labelSm;
  final TextStyle overline;
  final TextStyle monoSm;

  static TextStyle _resolve(
    PosTokenSet tokens,
    PosTypeStyle style,
    String family,
    List<String> fallback, {
    bool tabular = false,
    Color? color,
  }) => TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: style.fontSize,
    fontWeight: style.fontWeight,
    height: style.lineHeight / style.fontSize,
    letterSpacing: style.letterSpacing,
    color: color ?? tokens.palette.onSurface,
    fontFeatures: tabular ? PosTypography.tabularFeatures : null,
  );
}

abstract final class PosColors {
  static Color get surface => PosTokenResolver.active.palette.surface;
  static Color get surfaceContainer => PosTokenResolver.active.palette.surfaceContainer;
  static Color get surfaceSubtle => PosTokenResolver.active.palette.surfaceSubtle;
  static Color get outline => PosTokenResolver.active.palette.outline;
  static Color get outlineVariant => PosTokenResolver.active.palette.outlineVariant;
  static Color get onSurface => PosTokenResolver.active.palette.onSurface;
  static Color get onSurfaceContainer => PosTokenResolver.active.palette.onSurfaceContainer;
  static Color get onSurfaceSubtle => PosTokenResolver.active.palette.onSurfaceSubtle;
  static Color get onSurfaceVariant => PosTokenResolver.active.palette.onSurfaceVariant;
  static Color get primary => PosTokenResolver.active.palette.primary;
  static Color get onPrimary => PosTokenResolver.active.palette.onPrimary;
  static Color get primaryContainer => PosTokenResolver.active.palette.primaryContainer;
  static Color get onPrimaryContainer => PosTokenResolver.active.palette.onPrimaryContainer;
  static Color get success => PosTokenResolver.active.palette.success;
  static Color get onSuccess => PosTokenResolver.active.palette.onSuccess;
  static Color get successContainer => PosTokenResolver.active.palette.successContainer;
  static Color get onSuccessContainer => PosTokenResolver.active.palette.onSuccessContainer;
  static Color get warning => PosTokenResolver.active.palette.warning;
  static Color get onWarning => PosTokenResolver.active.palette.onWarning;
  static Color get warningContainer => PosTokenResolver.active.palette.warningContainer;
  static Color get onWarningContainer => PosTokenResolver.active.palette.onWarningContainer;
  static Color get error => PosTokenResolver.active.palette.error;
  static Color get onError => PosTokenResolver.active.palette.onError;
  static Color get errorContainer => PosTokenResolver.active.palette.errorContainer;
  static Color get onErrorContainer => PosTokenResolver.active.palette.onErrorContainer;
  static Color get scrim => PosTokenResolver.active.palette.scrim;
  static Color get selected => PosTokenResolver.active.palette.selected ?? primaryContainer;
  static Color get selectedBorder => PosTokenResolver.active.palette.selectedBorder ?? primary;
  static Color get onSelected => PosTokenResolver.active.palette.onSelected ?? onPrimaryContainer;
  static Color get selectedSegment =>
      PosTokenResolver.active.palette.selectedSegment ?? surfaceContainer;
  static Color get offline => PosTokenResolver.active.palette.offline ?? warningContainer;
  static Color get onOffline => PosTokenResolver.active.palette.onOffline ?? onWarning;
  static Color get shadow => PosTokenResolver.active.palette.shadow ?? onSurface;
  static Color get codeBackground => PosTokenResolver.active.palette.codeBackground ?? surface;
  static Color get codeForeground => PosTokenResolver.active.palette.codeForeground ?? onSurface;
  static Color get cameraBackdrop => PosTokenResolver.active.palette.cameraBackdrop ?? onSurface;
  static Color get onCameraBackdrop =>
      PosTokenResolver.active.palette.onCameraBackdrop ?? onPrimary;
  static Color get onCameraBackdropVariant =>
      PosTokenResolver.active.palette.onCameraBackdropVariant ?? surfaceSubtle;
  static Color get scanAction => PosTokenResolver.active.palette.scanAction ?? primary;
  static Color get onScanAction => PosTokenResolver.active.palette.onScanAction ?? onPrimary;
  static Color get popover => PosTokenResolver.active.palette.popover ?? surfaceContainer;
  static Color get popoverEdge => PosTokenResolver.active.palette.popoverEdge;
  static Color get popoverBorder => PosTokenResolver.active.palette.popoverBorder ?? outlineVariant;
}

abstract final class PosTypography {
  static const List<FontFeature> tabularFeatures = <FontFeature>[FontFeature.tabularFigures()];

  static String get displayFontFamily => PosTokenResolver.active.typography.displayFontFamily;
  static List<String> get displayFontFallback =>
      PosTokenResolver.active.typography.displayFontFallback;
  static String get sansFontFamily => PosTokenResolver.active.typography.sansFontFamily;
  static List<String> get sansFontFallback => PosTokenResolver.active.typography.sansFontFallback;
  static String get monoFontFamily => PosTokenResolver.active.typography.monoFontFamily;
  static List<String> get monoFontFallback => PosTokenResolver.active.typography.monoFontFallback;
  static TextStyle get displayLg => PosTokenResolver._textStyles.displayLg;
  static TextStyle get displayLgMobile => PosTokenResolver._textStyles.displayLgMobile;
  static TextStyle get headlineLg => PosTokenResolver._textStyles.headlineLg;
  static TextStyle get headlineMd => PosTokenResolver._textStyles.headlineMd;
  static TextStyle get titleMd => PosTokenResolver._textStyles.titleMd;
  static TextStyle get bodyMd => PosTokenResolver._textStyles.bodyMd;
  static TextStyle get labelLg => PosTokenResolver._textStyles.labelLg;
  static TextStyle get labelMd => PosTokenResolver._textStyles.labelMd;
  static TextStyle get labelSm => PosTokenResolver._textStyles.labelSm;
  static TextStyle get overline => PosTokenResolver._textStyles.overline;
  static TextStyle get monoSm => PosTokenResolver._textStyles.monoSm;
}

abstract final class Spacing {
  static double get xxs => PosTokenResolver.active.spacing.xxs;
  static double get xs => PosTokenResolver.active.spacing.xs;
  static double get sm => PosTokenResolver.active.spacing.sm;
  static double get md => PosTokenResolver.active.spacing.md;
  static double get lg => PosTokenResolver.active.spacing.lg;
  static double get xl => PosTokenResolver.active.spacing.xl;
  static double get section => PosTokenResolver.active.spacing.section;
  static double get pageMargin => PosTokenResolver.active.spacing.pageMargin;
  static double get pageMarginMobile => PosTokenResolver.active.spacing.pageMarginMobile;
  static double get tabletBreakpoint => PosTokenResolver.active.spacing.tabletBreakpoint;
}

abstract final class PosIconSize {
  static double get xs => PosTokenResolver.active.iconSizes.xs;
  static double get sm => PosTokenResolver.active.iconSizes.sm;
  static double get md => PosTokenResolver.active.iconSizes.md;
  static double get lg => PosTokenResolver.active.iconSizes.lg;
  static double get xl => PosTokenResolver.active.iconSizes.xl;
  static double get xxl => PosTokenResolver.active.iconSizes.xxl;
  static double get hero => PosTokenResolver.active.iconSizes.hero;
}

abstract final class Radii {
  static double get sm => PosTokenResolver.active.radii.sm;
  static double get control => PosTokenResolver.active.radii.control;
  static double get card => PosTokenResolver.active.radii.card;
  static double get sheet => PosTokenResolver.active.radii.sheet;
  static double get heroCard => PosTokenResolver.active.radii.heroCard;
  static double get panel => PosTokenResolver.active.radii.panel;
  static double get pill => PosTokenResolver.active.radii.pill;

  static BorderRadius get smRadius => BorderRadius.all(Radius.circular(sm));
  static BorderRadius get controlRadius => BorderRadius.all(Radius.circular(control));
  static BorderRadius get cardRadius => BorderRadius.all(Radius.circular(card));
  static BorderRadius get sheetRadius => BorderRadius.all(Radius.circular(sheet));
  static BorderRadius get heroCardRadius => BorderRadius.all(Radius.circular(heroCard));
  static BorderRadius get panelRadius => BorderRadius.all(Radius.circular(panel));
  static BorderRadius get pillRadius => BorderRadius.all(Radius.circular(pill));
}

abstract final class Motion {
  static Duration get stateChange => PosTokenResolver.active.motion.stateChange;
  static Duration get surfaceEnter => PosTokenResolver.active.motion.surfaceEnter;
  static Duration get surfaceExit => PosTokenResolver.active.motion.surfaceExit;
  static Duration get drawerEnter => PosTokenResolver.active.motion.drawerEnter;
  static Duration get drawerExit => PosTokenResolver.active.motion.drawerExit;
  static Duration get rowFlash => PosTokenResolver.active.motion.rowFlash;
  static Curve get stateChangeCurve => PosTokenResolver.active.motion.stateChangeCurve;
  static Curve get surfaceEnterCurve => PosTokenResolver.active.motion.surfaceEnterCurve;
  static Curve get surfaceExitCurve => PosTokenResolver.active.motion.surfaceExitCurve;
  static Curve get drawerExitCurve => PosTokenResolver.active.motion.drawerExitCurve;
}

abstract final class PosShadows {
  static List<BoxShadow> get popover => _elevated(PosTokenResolver.active.shadows.popoverOpacity);
  static List<BoxShadow> get selectMenu =>
      _elevated(PosTokenResolver.active.shadows.selectMenuOpacity);

  static List<BoxShadow> _elevated(double alpha) => List<BoxShadow>.unmodifiable(<BoxShadow>[
    BoxShadow(
      color: PosColors.shadow.withValues(alpha: alpha),
      blurRadius: PosTokenResolver.active.shadows.blurRadius,
      offset: PosTokenResolver.active.shadows.offset,
    ),
  ]);
}
