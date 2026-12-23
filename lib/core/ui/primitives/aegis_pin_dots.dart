import 'dart:math' as math;

import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Fixed 6-dot obscured passcode indicator per ADR-0004.
///
/// Announces only the count of entered digits in [Semantics] and never exposes
/// raw PIN characters.
class AegisPinDots extends StatelessWidget {
  const AegisPinDots({
    required this.enteredLength,
    this.hasError = false,
    this.errorMessage,
    this.shakeKey = 0,
    this.semanticContext = 'Passcode',
    super.key,
  });

  /// Fixed passcode length mandated by ADR-0004.
  static const int pinLength = 6;

  static const double _dotSize = 14;
  static const double _dotBorderWidth = 1.5;
  static const Duration _shakeDuration = Duration(milliseconds: 300);
  static const double _shakeAmplitude = 8;

  final int enteredLength;
  final bool hasError;
  final String? errorMessage;

  /// Increment this counter on repeated invalid PIN submissions to replay the
  /// horizontal error shake animation.
  final int shakeKey;

  /// Accessible label prefix announced alongside the entered digit count.
  final String semanticContext;

  @override
  Widget build(BuildContext context) {
    final clampedLength = enteredLength.clamp(0, pinLength);
    final caption = errorMessage;

    final dotRow = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (var i = 0; i < pinLength; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: AegisSpacing.lg),
          _PinDot(isFilled: i < clampedLength, hasError: hasError),
        ],
      ],
    );

    final animatedDots = TweenAnimationBuilder<double>(
      key: ValueKey<int>(hasError ? shakeKey : -1),
      tween: Tween<double>(begin: 0, end: hasError ? 1 : 0),
      duration: hasError ? _shakeDuration : Duration.zero,
      builder: (BuildContext context, double value, Widget? child) {
        final offsetX = hasError
            ? math.sin(value * math.pi * 6) * _shakeAmplitude * (1 - value)
            : 0.0;
        return Transform.translate(offset: Offset(offsetX, 0), child: child);
      },
      child: dotRow,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Semantics(
          label: '$semanticContext: $clampedLength of $pinLength digits entered',
          child: ExcludeSemantics(child: animatedDots),
        ),
        if (caption != null && caption.isNotEmpty) ...<Widget>[
          const SizedBox(height: AegisSpacing.sm),
          Semantics(
            liveRegion: true,
            child: Text(
              caption,
              textAlign: TextAlign.center,
              style: AegisTypography.labelSm.copyWith(color: AegisColors.onErrorContainer),
            ),
          ),
        ],
      ],
    );
  }
}

class _PinDot extends StatelessWidget {
  const _PinDot({required this.isFilled, required this.hasError});

  final bool isFilled;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final activeColor = hasError ? AegisColors.error : AegisColors.onSurface;
    final hollowBorderColor = hasError ? AegisColors.error : AegisColors.outline;

    return AnimatedContainer(
      duration: AegisMotion.stateChange,
      curve: AegisMotion.stateChangeCurve,
      width: AegisPinDots._dotSize,
      height: AegisPinDots._dotSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isFilled ? activeColor : Colors.transparent,
        border: Border.all(
          color: isFilled ? activeColor : hollowBorderColor,
          width: AegisPinDots._dotBorderWidth,
        ),
      ),
    );
  }
}
