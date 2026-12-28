import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

final class PosTheme {
  const PosTheme._();

  static final ColorScheme _lightColorScheme = ColorScheme.fromSeed(seedColor: PosColors.primary)
      .copyWith(
        primary: PosColors.primary,
        onPrimary: PosColors.onPrimary,
        primaryContainer: PosColors.primaryContainer,
        onPrimaryContainer: PosColors.onPrimaryContainer,
        surface: PosColors.surface,
        onSurface: PosColors.onSurface,
        onSurfaceVariant: PosColors.onSurfaceVariant,
        surfaceContainerLowest: PosColors.surfaceContainer,
        surfaceContainerLow: PosColors.surface,
        surfaceContainer: PosColors.surfaceContainer,
        surfaceContainerHigh: PosColors.surfaceSubtle,
        surfaceContainerHighest: PosColors.surfaceSubtle,
        outline: PosColors.outline,
        outlineVariant: PosColors.outlineVariant,
        error: PosColors.error,
        onError: PosColors.onError,
        errorContainer: PosColors.errorContainer,
        onErrorContainer: PosColors.onErrorContainer,
        scrim: PosColors.scrim,
      );

  static const TextTheme _textTheme = TextTheme(
    displayLarge: PosTypography.displayLg,
    displayMedium: PosTypography.displayLgMobile,
    headlineLarge: PosTypography.headlineLg,
    headlineMedium: PosTypography.headlineMd,
    titleMedium: PosTypography.titleMd,
    bodyMedium: PosTypography.bodyMd,
    labelLarge: PosTypography.labelLg,
    labelMedium: PosTypography.labelMd,
    labelSmall: PosTypography.labelSm,
  );

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: _lightColorScheme,
    scaffoldBackgroundColor: PosColors.surface,
    canvasColor: PosColors.surface,
    fontFamily: PosTypography.sansFontFamily,
    fontFamilyFallback: PosTypography.sansFontFallback,
    textTheme: _textTheme,
    appBarTheme: const AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: PosColors.surface,
      foregroundColor: PosColors.onSurface,
      centerTitle: false,
      titleTextStyle: PosTypography.titleMd,
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      color: PosColors.surfaceContainer,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.cardRadius,
        side: BorderSide(color: PosColors.outlineVariant),
      ),
    ),
    dialogTheme: const DialogThemeData(
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: PosColors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.sheetRadius,
        side: BorderSide(color: PosColors.outlineVariant),
      ),
      titleTextStyle: PosTypography.headlineMd,
      contentTextStyle: PosTypography.bodyMd,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      elevation: 0,
      modalElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: PosColors.surfaceContainer,
      modalBackgroundColor: PosColors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
      ),
    ),
    dividerTheme: const DividerThemeData(color: PosColors.outlineVariant, thickness: 1, space: 1),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: PosColors.surfaceContainer,
      contentPadding: EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
      border: OutlineInputBorder(
        borderRadius: Radii.controlRadius,
        borderSide: BorderSide(color: PosColors.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: Radii.controlRadius,
        borderSide: BorderSide(color: PosColors.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: Radii.controlRadius,
        borderSide: BorderSide(color: PosColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: Radii.controlRadius,
        borderSide: BorderSide(color: PosColors.error),
      ),
    ),
  );
}
