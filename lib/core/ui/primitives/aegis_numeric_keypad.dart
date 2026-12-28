import 'dart:math';

import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Input layout mode for [AegisNumericKeypad].
enum AegisKeypadMode {
  /// Circular 64x64dp keys with Clear and Backspace for PIN entry.
  pinCircular,

  /// Rounded rectangular 56dp-high keys with 000, 0, and Backspace for IDR amounts.
  currencyGrid,
}

/// Tactile 3x4 numeric keypad enforcing explicit key heights >= 56dp / 64dp
/// (`TOK-06`) and deterministic anti-shoulder-surfing digit shuffling.
class AegisNumericKeypad extends StatelessWidget {
  const AegisNumericKeypad({
    required this.onDigitPressed,
    required this.onBackspace,
    this.mode = AegisKeypadMode.pinCircular,
    this.onClear,
    this.randomizeDigits = false,
    this.shuffleSeed,
    this.enabled = true,
    this.spacing = AegisSpacing.md,
    super.key,
  });

  /// Explicit key height for [AegisKeypadMode.pinCircular] (`TOK-06`).
  static const double pinKeyHeight = 64;

  /// Explicit key height for [AegisKeypadMode.currencyGrid] (`TOK-06`).
  static const double currencyKeyHeight = 56;

  static const List<String> _standardDigits = <String>[
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '0',
  ];

  final ValueChanged<String> onDigitPressed;
  final VoidCallback onBackspace;
  final AegisKeypadMode mode;
  final VoidCallback? onClear;
  final bool randomizeDigits;
  final int? shuffleSeed;
  final bool enabled;
  final double spacing;

  /// Returns the ordered 10 digits for the keypad.
  ///
  /// When [randomizeDigits] is true, performs a deterministic Fisher-Yates
  /// shuffle seeded by [shuffleSeed] (defaulting to `0`) without reading
  /// wall-clock time (`FIN-06`).
  static List<String> buildDigitOrder({bool randomizeDigits = false, int? shuffleSeed}) {
    final digits = List<String>.from(_standardDigits);
    if (!randomizeDigits) {
      return digits;
    }
    final random = Random(shuffleSeed ?? 0);
    for (var i = digits.length - 1; i > 0; i--) {
      final j = random.nextInt(i + 1);
      final temp = digits[i];
      digits[i] = digits[j];
      digits[j] = temp;
    }
    return digits;
  }

  @override
  Widget build(BuildContext context) {
    final digits = buildDigitOrder(
      randomizeDigits: mode == AegisKeypadMode.pinCircular && randomizeDigits,
      shuffleSeed: shuffleSeed,
    );

    final bottomLeft = switch (mode) {
      AegisKeypadMode.pinCircular => _ActionKey(
        key: const ValueKey<String>('keypad-clear'),
        label: 'Clear',
        semanticLabel: 'Clear passcode',
        mode: mode,
        enabled: enabled && onClear != null,
        onTap: onClear,
      ),
      AegisKeypadMode.currencyGrid => _DigitKey(
        key: const ValueKey<String>('keypad-triple-zero'),
        label: '000',
        semanticLabel: 'Triple zero',
        mode: mode,
        enabled: enabled,
        onTap: () => onDigitPressed('000'),
      ),
    };

    final bottomCenter = _DigitKey(
      key: ValueKey<String>('keypad-digit-${digits[9]}'),
      label: digits[9],
      semanticLabel: digits[9],
      mode: mode,
      enabled: enabled,
      onTap: () => onDigitPressed(digits[9]),
    );

    final bottomRight = _ActionKey(
      key: const ValueKey<String>('keypad-backspace'),
      icon: Icons.backspace_outlined,
      semanticLabel: 'Backspace',
      mode: mode,
      enabled: enabled,
      onTap: onBackspace,
    );

    final grid = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _buildRow(digits.sublist(0, 3)),
        SizedBox(height: spacing),
        _buildRow(digits.sublist(3, 6)),
        SizedBox(height: spacing),
        _buildRow(digits.sublist(6, 9)),
        SizedBox(height: spacing),
        Row(
          children: <Widget>[
            Expanded(child: bottomLeft),
            SizedBox(width: spacing),
            Expanded(child: bottomCenter),
            SizedBox(width: spacing),
            Expanded(child: bottomRight),
          ],
        ),
      ],
    );

    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: mode == AegisKeypadMode.pinCircular
          ? Center(
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 280), child: grid),
            )
          : grid,
    );
  }

  Widget _buildRow(List<String> rowDigits) {
    return Row(
      children: <Widget>[
        for (var i = 0; i < rowDigits.length; i++) ...<Widget>[
          if (i > 0) SizedBox(width: spacing),
          Expanded(
            child: _DigitKey(
              key: ValueKey<String>('keypad-digit-${rowDigits[i]}'),
              label: rowDigits[i],
              semanticLabel: rowDigits[i],
              mode: mode,
              enabled: enabled,
              onTap: () => onDigitPressed(rowDigits[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({
    required this.label,
    required this.semanticLabel,
    required this.mode,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final String label;
  final String semanticLabel;
  final AegisKeypadMode mode;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isCircular = mode == AegisKeypadMode.pinCircular;
    final keyHeight = isCircular
        ? AegisNumericKeypad.pinKeyHeight
        : AegisNumericKeypad.currencyKeyHeight;
    final textStyle = label.length > 1
        ? AegisTypography.labelLg.copyWith(fontFeatures: AegisTypography.tabularFeatures)
        : AegisTypography.headlineMd.copyWith(fontFeatures: AegisTypography.tabularFeatures);

    return _KeypadKeyShell(
      height: keyHeight,
      isCircular: isCircular,
      semanticLabel: semanticLabel,
      enabled: enabled,
      onTap: enabled ? onTap : null,
      child: Text(label, style: textStyle),
    );
  }
}

class _ActionKey extends StatelessWidget {
  const _ActionKey({
    required this.semanticLabel,
    required this.mode,
    required this.enabled,
    required this.onTap,
    this.label,
    this.icon,
    super.key,
  });

  final String semanticLabel;
  final AegisKeypadMode mode;
  final bool enabled;
  final VoidCallback? onTap;
  final String? label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isCircular = mode == AegisKeypadMode.pinCircular;
    final keyHeight = isCircular
        ? AegisNumericKeypad.pinKeyHeight
        : AegisNumericKeypad.currencyKeyHeight;

    final Widget content;
    if (icon != null) {
      content = Icon(icon, size: 22, color: AegisColors.onSurface);
    } else {
      content = Text(
        label ?? '',
        style: AegisTypography.labelMd.copyWith(
          color: AegisColors.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    return _KeypadKeyShell(
      height: keyHeight,
      isCircular: isCircular,
      semanticLabel: semanticLabel,
      enabled: enabled,
      onTap: enabled ? onTap : null,
      backgroundColor: isCircular ? Colors.transparent : AegisColors.surfaceSubtle,
      showBorder: !isCircular,
      child: content,
    );
  }
}

class _KeypadKeyShell extends StatelessWidget {
  const _KeypadKeyShell({
    required this.height,
    required this.isCircular,
    required this.semanticLabel,
    required this.enabled,
    required this.onTap,
    required this.child,
    this.backgroundColor = AegisColors.surfaceSubtle,
    this.showBorder = false,
  });

  final double height;
  final bool isCircular;
  final String semanticLabel;
  final bool enabled;
  final VoidCallback? onTap;
  final Widget child;
  final Color backgroundColor;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final shape = isCircular
        ? const CircleBorder()
        : RoundedRectangleBorder(
            borderRadius: AegisRadii.controlRadius,
            side: showBorder
                ? const BorderSide(color: AegisColors.outlineVariant)
                : BorderSide.none,
          );

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: SizedBox(
            width: isCircular ? height : double.infinity,
            height: height,
            child: Material(
              color: backgroundColor,
              shape: shape,
              child: InkWell(
                customBorder: shape,
                onTap: onTap,
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
