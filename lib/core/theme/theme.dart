import 'package:flutter/material.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';

final class PosTheme {
  const PosTheme._();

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

  static ThemeData get light => fromPalette(PosPalette.defaults);

  static ThemeData fromPalette(
    PosPalette palette, {
    PosCopy copy = PosCopy.defaults,
    PosStrings strings = PosStrings.english,
  }) {
    final colorScheme = ColorScheme.fromSeed(seedColor: palette.primary).copyWith(
      primary: palette.primary,
      onPrimary: palette.onPrimary,
      primaryContainer: palette.primaryContainer,
      onPrimaryContainer: palette.onPrimaryContainer,
      surface: palette.surface,
      onSurface: palette.onSurface,
      onSurfaceVariant: palette.onSurfaceVariant,
      surfaceContainerLowest: palette.surfaceContainer,
      surfaceContainerLow: palette.surface,
      surfaceContainer: palette.surfaceContainer,
      surfaceContainerHigh: palette.surfaceSubtle,
      surfaceContainerHighest: palette.surfaceSubtle,
      outline: palette.outline,
      outlineVariant: palette.outlineVariant,
      error: palette.error,
      onError: palette.onError,
      errorContainer: palette.errorContainer,
      onErrorContainer: palette.onErrorContainer,
      scrim: palette.scrim,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.surface,
      canvasColor: palette.surface,
      fontFamily: PosTypography.sansFontFamily,
      fontFamilyFallback: PosTypography.sansFontFallback,
      textTheme: _textTheme,
      extensions: <ThemeExtension<dynamic>>[palette, copy, strings],
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: palette.surface,
        foregroundColor: palette.onSurface,
        centerTitle: false,
        titleTextStyle: PosTypography.titleMd,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        color: palette.surfaceContainer,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.cardRadius,
          side: BorderSide(color: palette.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: palette.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.sheetRadius,
          side: BorderSide(color: palette.outlineVariant),
        ),
        titleTextStyle: PosTypography.headlineMd,
        contentTextStyle: PosTypography.bodyMd,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 0,
        modalElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: palette.surfaceContainer,
        modalBackgroundColor: palette.surfaceContainer,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
        ),
      ),
      dividerTheme: DividerThemeData(color: palette.outlineVariant, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
        border: OutlineInputBorder(
          borderRadius: Radii.controlRadius,
          borderSide: BorderSide(color: palette.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: Radii.controlRadius,
          borderSide: BorderSide(color: palette.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: Radii.controlRadius,
          borderSide: BorderSide(color: palette.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: Radii.controlRadius,
          borderSide: BorderSide(color: palette.error),
        ),
      ),
    );
  }
}

extension PosThemeStrings on ThemeData {
  ThemeData withStrings(PosStrings strings) => copyWith(
    extensions: <ThemeExtension<dynamic>>[
      extension<PosPalette>() ?? PosPalette.defaults,
      extension<PosCopy>() ?? PosCopy.defaults,
      strings,
    ],
  );
}
