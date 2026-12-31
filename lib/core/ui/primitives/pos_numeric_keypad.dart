import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/pos_haptics.dart';
import 'package:pos/core/ui/primitives/pos_press_scale.dart';
import 'package:pos/core/ui/store_money_scope.dart';

enum KeypadMode { pinCircular, currencyGrid, phoneGrid }

class PosNumericKeypad extends StatelessWidget {
  const PosNumericKeypad({
    required this.onDigitPressed,
    required this.onBackspace,
    this.mode = KeypadMode.pinCircular,
    this.onClear,
    this.randomizeDigits = false,
    this.shuffleSeed,
    this.enabled = true,
    this.spacing,
    super.key,
  });

  static const double pinKeyHeight = 64;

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
  final KeypadMode mode;
  final VoidCallback? onClear;
  final bool randomizeDigits;
  final int? shuffleSeed;
  final bool enabled;
  final double? spacing;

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

  double get _spacing => spacing ?? Spacing.md;

  @override
  Widget build(BuildContext context) {
    final digits = buildDigitOrder(
      randomizeDigits: mode == KeypadMode.pinCircular && randomizeDigits,
      shuffleSeed: shuffleSeed,
    );

    final bottomLeft = switch (mode) {
      KeypadMode.pinCircular => _ActionKey(
        key: const ValueKey<String>('keypad-clear'),
        label: context.strings.common.clear,
        semanticLabel: context.strings.common.clearPasscode,
        mode: mode,
        enabled: enabled && onClear != null,
        onTap: onClear,
      ),
      KeypadMode.currencyGrid when context.storeMoney.currency.decimalDigits == 0 => _DigitKey(
        key: const ValueKey<String>('keypad-triple-zero'),
        label: '000',
        semanticLabel: context.strings.common.tripleZero,
        mode: mode,
        enabled: enabled,
        onTap: () => onDigitPressed('000'),
      ),
      KeypadMode.currencyGrid => _DigitKey(
        key: const ValueKey<String>('keypad-double-zero'),
        label: '00',
        semanticLabel: context.strings.common.doubleZero,
        mode: mode,
        enabled: enabled,
        onTap: () => onDigitPressed('00'),
      ),
      KeypadMode.phoneGrid => _DigitKey(
        key: const ValueKey<String>('keypad-plus'),
        label: '+',
        semanticLabel: context.strings.common.plus,
        mode: mode,
        enabled: enabled,
        onTap: () => onDigitPressed('+'),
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
      icon: LucideIcons.delete,
      semanticLabel: context.strings.common.backspace,
      mode: mode,
      enabled: enabled,
      onTap: onBackspace,
    );

    final grid = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _DigitRow(
          digits: digits.sublist(0, 3),
          spacing: _spacing,
          mode: mode,
          enabled: enabled,
          onDigitPressed: onDigitPressed,
        ),
        SizedBox(height: _spacing),
        _DigitRow(
          digits: digits.sublist(3, 6),
          spacing: _spacing,
          mode: mode,
          enabled: enabled,
          onDigitPressed: onDigitPressed,
        ),
        SizedBox(height: _spacing),
        _DigitRow(
          digits: digits.sublist(6, 9),
          spacing: _spacing,
          mode: mode,
          enabled: enabled,
          onDigitPressed: onDigitPressed,
        ),
        SizedBox(height: _spacing),
        Row(
          children: <Widget>[
            Expanded(child: bottomLeft),
            SizedBox(width: _spacing),
            Expanded(child: bottomCenter),
            SizedBox(width: _spacing),
            Expanded(child: bottomRight),
          ],
        ),
      ],
    );

    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: mode == KeypadMode.pinCircular
          ? Center(
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 280), child: grid),
            )
          : grid,
    );
  }
}

class _DigitRow extends StatelessWidget {
  const _DigitRow({
    required this.digits,
    required this.spacing,
    required this.mode,
    required this.enabled,
    required this.onDigitPressed,
  });

  final List<String> digits;
  final double spacing;
  final KeypadMode mode;
  final bool enabled;
  final ValueChanged<String> onDigitPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (var i = 0; i < digits.length; i++) ...<Widget>[
          if (i > 0) SizedBox(width: spacing),
          Expanded(
            child: _DigitKey(
              key: ValueKey<String>('keypad-digit-${digits[i]}'),
              label: digits[i],
              semanticLabel: digits[i],
              mode: mode,
              enabled: enabled,
              onTap: () => onDigitPressed(digits[i]),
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
  final KeypadMode mode;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isCircular = mode == KeypadMode.pinCircular;
    final keyHeight = isCircular
        ? PosNumericKeypad.pinKeyHeight
        : PosNumericKeypad.currencyKeyHeight;
    final textStyle = label.length > 1
        ? PosTypography.labelLg.copyWith(fontFeatures: PosTypography.tabularFeatures)
        : PosTypography.headlineMd.copyWith(fontFeatures: PosTypography.tabularFeatures);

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
  final KeypadMode mode;
  final bool enabled;
  final VoidCallback? onTap;
  final String? label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isCircular = mode == KeypadMode.pinCircular;
    final keyHeight = isCircular
        ? PosNumericKeypad.pinKeyHeight
        : PosNumericKeypad.currencyKeyHeight;

    final Widget content;
    if (icon != null) {
      content = Icon(icon, size: PosIconSize.xl, color: PosColors.onSurface);
    } else {
      content = Text(
        label ?? '',
        style: PosTypography.labelMd.copyWith(
          color: PosColors.onSurfaceVariant,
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
      backgroundColor: isCircular ? Colors.transparent : PosColors.surfaceSubtle,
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
    this.backgroundColor,
    this.showBorder = false,
  });

  final double height;
  final bool isCircular;
  final String semanticLabel;
  final bool enabled;
  final VoidCallback? onTap;
  final Widget child;
  final Color? backgroundColor;
  final bool showBorder;

  Color get _backgroundColor => backgroundColor ?? PosColors.surfaceSubtle;

  @override
  Widget build(BuildContext context) {
    final shape = isCircular
        ? const CircleBorder()
        : RoundedRectangleBorder(
            borderRadius: Radii.controlRadius,
            side: showBorder ? BorderSide(color: PosColors.outlineVariant) : BorderSide.none,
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
            child: PosPressScale(
              enabled: enabled && onTap != null,
              child: Material(
                color: _backgroundColor,
                shape: shape,
                child: InkWell(
                  customBorder: shape,
                  onTap: onTap == null
                      ? null
                      : () {
                          PosHaptics.tap();
                          onTap?.call();
                        },
                  child: Center(child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
