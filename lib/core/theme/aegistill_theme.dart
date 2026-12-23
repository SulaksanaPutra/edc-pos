import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Zero-tint, zero-elevation Material 3 theme built exclusively from
/// [AegisColors], [AegisTypography], [AegisSpacing], and [AegisRadii].
final class AegisTheme {
  const AegisTheme._();

  static final ColorScheme _lightColorScheme = ColorScheme.fromSeed(seedColor: AegisColors.primary)
      .copyWith(
        primary: AegisColors.primary,
        onPrimary: AegisColors.onPrimary,
        primaryContainer: AegisColors.primaryContainer,
        onPrimaryContainer: AegisColors.onPrimaryContainer,
        surface: AegisColors.surface,
        onSurface: AegisColors.onSurface,
        onSurfaceVariant: AegisColors.onSurfaceVariant,
        surfaceContainerLowest: AegisColors.surfaceContainer,
        surfaceContainerLow: AegisColors.surface,
        surfaceContainer: AegisColors.surfaceContainer,
        surfaceContainerHigh: AegisColors.surfaceSubtle,
        surfaceContainerHighest: AegisColors.surfaceSubtle,
        outline: AegisColors.outline,
        outlineVariant: AegisColors.outlineVariant,
        error: AegisColors.error,
        onError: AegisColors.onError,
        errorContainer: AegisColors.errorContainer,
        onErrorContainer: AegisColors.onErrorContainer,
        scrim: AegisColors.scrim,
      );

  static const TextTheme _textTheme = TextTheme(
    displayLarge: AegisTypography.displayLg,
    displayMedium: AegisTypography.displayLgMobile,
    headlineLarge: AegisTypography.headlineLg,
    headlineMedium: AegisTypography.headlineMd,
    titleMedium: AegisTypography.titleMd,
    bodyMedium: AegisTypography.bodyMd,
    labelLarge: AegisTypography.labelLg,
    labelMedium: AegisTypography.labelMd,
    labelSmall: AegisTypography.labelSm,
  );

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: _lightColorScheme,
    scaffoldBackgroundColor: AegisColors.surface,
    canvasColor: AegisColors.surface,
    fontFamily: AegisTypography.sansFontFamily,
    fontFamilyFallback: AegisTypography.sansFontFallback,
    textTheme: _textTheme,
    appBarTheme: const AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: AegisColors.surface,
      foregroundColor: AegisColors.onSurface,
      centerTitle: false,
      titleTextStyle: AegisTypography.titleMd,
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      color: AegisColors.surfaceContainer,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: AegisRadii.cardRadius,
        side: BorderSide(color: AegisColors.outlineVariant),
      ),
    ),
    dialogTheme: const DialogThemeData(
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: AegisColors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: AegisRadii.sheetRadius,
        side: BorderSide(color: AegisColors.outlineVariant),
      ),
      titleTextStyle: AegisTypography.headlineMd,
      contentTextStyle: AegisTypography.bodyMd,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      elevation: 0,
      modalElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: AegisColors.surfaceContainer,
      modalBackgroundColor: AegisColors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AegisRadii.sheet)),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AegisColors.outlineVariant, thickness: 1, space: 1),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: AegisColors.surfaceContainer,
      contentPadding: EdgeInsets.symmetric(horizontal: AegisSpacing.lg, vertical: AegisSpacing.md),
      border: OutlineInputBorder(
        borderRadius: AegisRadii.controlRadius,
        borderSide: BorderSide(color: AegisColors.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AegisRadii.controlRadius,
        borderSide: BorderSide(color: AegisColors.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AegisRadii.controlRadius,
        borderSide: BorderSide(color: AegisColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AegisRadii.controlRadius,
        borderSide: BorderSide(color: AegisColors.error),
      ),
    ),
  );
}
