import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_press_scale.dart';

class PosPressable extends StatelessWidget {
  const PosPressable({
    required this.child,
    super.key,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
    this.semanticLabel,
    this.enableScale = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadius;
  final String? semanticLabel;
  final bool enableScale;

  BorderRadius get _borderRadius => borderRadius ?? Radii.controlRadius;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onTap != null || onLongPress != null;
    final Widget interactive = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: _borderRadius,
        child: child,
      ),
    );
    final content = enableScale
        ? PosPressScale(enabled: isEnabled, child: interactive)
        : interactive;
    if (semanticLabel != null) {
      return Semantics(button: true, label: semanticLabel, child: content);
    }
    return content;
  }
}
