import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

final class PosPalette extends ThemeExtension<PosPalette> {
  const PosPalette({
    required this.surface,
    required this.surfaceContainer,
    required this.surfaceSubtle,
    required this.outline,
    required this.outlineVariant,
    required this.onSurface,
    required this.onSurfaceContainer,
    required this.onSurfaceSubtle,
    required this.onSurfaceVariant,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.scrim,
  });

  static const PosPalette defaults = PosPalette(
    surface: PosColors.surface,
    surfaceContainer: PosColors.surfaceContainer,
    surfaceSubtle: PosColors.surfaceSubtle,
    outline: PosColors.outline,
    outlineVariant: PosColors.outlineVariant,
    onSurface: PosColors.onSurface,
    onSurfaceContainer: PosColors.onSurfaceContainer,
    onSurfaceSubtle: PosColors.onSurfaceSubtle,
    onSurfaceVariant: PosColors.onSurfaceVariant,
    primary: PosColors.primary,
    onPrimary: PosColors.onPrimary,
    primaryContainer: PosColors.primaryContainer,
    onPrimaryContainer: PosColors.onPrimaryContainer,
    success: PosColors.success,
    onSuccess: PosColors.onSuccess,
    successContainer: PosColors.successContainer,
    onSuccessContainer: PosColors.onSuccessContainer,
    warning: PosColors.warning,
    onWarning: PosColors.onWarning,
    warningContainer: PosColors.warningContainer,
    onWarningContainer: PosColors.onWarningContainer,
    error: PosColors.error,
    onError: PosColors.onError,
    errorContainer: PosColors.errorContainer,
    onErrorContainer: PosColors.onErrorContainer,
    scrim: PosColors.scrim,
  );

  final Color surface;
  final Color surfaceContainer;
  final Color surfaceSubtle;
  final Color outline;
  final Color outlineVariant;
  final Color onSurface;
  final Color onSurfaceContainer;
  final Color onSurfaceSubtle;
  final Color onSurfaceVariant;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color scrim;

  @override
  PosPalette copyWith({
    Color? surface,
    Color? surfaceContainer,
    Color? surfaceSubtle,
    Color? outline,
    Color? outlineVariant,
    Color? onSurface,
    Color? onSurfaceContainer,
    Color? onSurfaceSubtle,
    Color? onSurfaceVariant,
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? error,
    Color? onError,
    Color? errorContainer,
    Color? onErrorContainer,
    Color? scrim,
  }) {
    return PosPalette(
      surface: surface ?? this.surface,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      outline: outline ?? this.outline,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceContainer: onSurfaceContainer ?? this.onSurfaceContainer,
      onSurfaceSubtle: onSurfaceSubtle ?? this.onSurfaceSubtle,
      onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorContainer: errorContainer ?? this.errorContainer,
      onErrorContainer: onErrorContainer ?? this.onErrorContainer,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  PosPalette lerp(covariant ThemeExtension<PosPalette>? other, double t) {
    if (other is! PosPalette) {
      return this;
    }
    return PosPalette(
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceContainer: Color.lerp(surfaceContainer, other.surfaceContainer, t) ?? surfaceContainer,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t) ?? surfaceSubtle,
      outline: Color.lerp(outline, other.outline, t) ?? outline,
      outlineVariant: Color.lerp(outlineVariant, other.outlineVariant, t) ?? outlineVariant,
      onSurface: Color.lerp(onSurface, other.onSurface, t) ?? onSurface,
      onSurfaceContainer:
          Color.lerp(onSurfaceContainer, other.onSurfaceContainer, t) ?? onSurfaceContainer,
      onSurfaceSubtle: Color.lerp(onSurfaceSubtle, other.onSurfaceSubtle, t) ?? onSurfaceSubtle,
      onSurfaceVariant: Color.lerp(onSurfaceVariant, other.onSurfaceVariant, t) ?? onSurfaceVariant,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t) ?? onPrimary,
      primaryContainer: Color.lerp(primaryContainer, other.primaryContainer, t) ?? primaryContainer,
      onPrimaryContainer:
          Color.lerp(onPrimaryContainer, other.onPrimaryContainer, t) ?? onPrimaryContainer,
      success: Color.lerp(success, other.success, t) ?? success,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t) ?? onSuccess,
      successContainer: Color.lerp(successContainer, other.successContainer, t) ?? successContainer,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t) ?? onSuccessContainer,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      onWarning: Color.lerp(onWarning, other.onWarning, t) ?? onWarning,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t) ?? warningContainer,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t) ?? onWarningContainer,
      error: Color.lerp(error, other.error, t) ?? error,
      onError: Color.lerp(onError, other.onError, t) ?? onError,
      errorContainer: Color.lerp(errorContainer, other.errorContainer, t) ?? errorContainer,
      onErrorContainer: Color.lerp(onErrorContainer, other.onErrorContainer, t) ?? onErrorContainer,
      scrim: Color.lerp(scrim, other.scrim, t) ?? scrim,
    );
  }
}

extension PosPaletteContext on BuildContext {
  PosPalette get posColors => Theme.of(this).extension<PosPalette>() ?? PosPalette.defaults;
}
