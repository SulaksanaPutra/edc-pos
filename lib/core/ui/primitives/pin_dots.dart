import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

class PinDots extends StatelessWidget {
  const PinDots({
    required this.enteredLength,
    this.hasError = false,
    this.errorMessage,
    this.shakeKey = 0,
    this.semanticContext = 'Passcode',
    super.key,
  });

  static const int pinLength = 6;

  static const double _dotSize = 14;
  static const double _dotBorderWidth = 1.5;
  static const Duration _shakeDuration = Duration(milliseconds: 300);
  static const double _shakeAmplitude = 8;

  final int enteredLength;
  final bool hasError;
  final String? errorMessage;

  final int shakeKey;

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
          if (i > 0) const SizedBox(width: Spacing.lg),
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
          const SizedBox(height: Spacing.sm),
          Semantics(
            liveRegion: true,
            child: Text(
              caption,
              textAlign: TextAlign.center,
              style: PosTypography.labelSm.copyWith(color: PosColors.onErrorContainer),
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
    final activeColor = hasError ? PosColors.error : PosColors.onSurface;
    final hollowBorderColor = hasError ? PosColors.error : PosColors.outline;

    return AnimatedContainer(
      duration: Motion.stateChange,
      curve: Motion.stateChangeCurve,
      width: PinDots._dotSize,
      height: PinDots._dotSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isFilled ? activeColor : Colors.transparent,
        border: Border.all(
          color: isFilled ? activeColor : hollowBorderColor,
          width: PinDots._dotBorderWidth,
        ),
      ),
    );
  }
}
