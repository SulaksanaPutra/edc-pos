import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

class PosIconButton extends StatelessWidget {
  const PosIconButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    super.key,
    this.color,
    this.backgroundColor,
    this.foregroundColor,
    this.iconSize,
    this.minSize = 48,
    this.borderRadius,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color? color;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? iconSize;
  final double minSize;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final effectiveMin = minSize < 48 ? 48.0 : minSize;
    final shape = borderRadius != null ? RoundedRectangleBorder(borderRadius: borderRadius!) : null;
    final hasStyle = backgroundColor != null || foregroundColor != null || shape != null;

    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: BoxConstraints(minWidth: effectiveMin, minHeight: effectiveMin),
      style: hasStyle
          ? IconButton.styleFrom(
              backgroundColor: backgroundColor,
              foregroundColor: foregroundColor,
              shape: shape,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            )
          : IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      icon: Icon(icon, size: iconSize ?? PosIconSize.lg, color: color),
    );
  }
}
