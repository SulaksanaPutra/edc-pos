import 'package:flutter/material.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';

class PosTextButton extends StatelessWidget {
  const PosTextButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.foregroundColor,
    this.disabledForegroundColor,
    this.leadingIcon,
    this.alignment,
    this.textAlign,
    this.minHeight = 48,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? foregroundColor;
  final Color? disabledForegroundColor;
  final IconData? leadingIcon;
  final AlignmentGeometry? alignment;
  final TextAlign? textAlign;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final palette = context.posColors;
    final effectiveMinHeight = minHeight < 48 ? 48.0 : minHeight;
    final style = TextButton.styleFrom(
      minimumSize: Size(48, effectiveMinHeight),
      foregroundColor: foregroundColor ?? palette.primary,
      disabledForegroundColor: disabledForegroundColor ?? palette.onSurfaceVariant,
      alignment: alignment,
    );
    final labelWidget = Text(
      label,
      style: PosTypography.labelLg,
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final icon = leadingIcon;
    if (icon != null) {
      return TextButton.icon(
        style: style,
        onPressed: onPressed,
        icon: Icon(icon, size: PosIconSize.lg),
        label: labelWidget,
      );
    }
    return TextButton(style: style, onPressed: onPressed, child: labelWidget);
  }
}
