import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Canonical docked bottom surface container with a top hairline border.
class AegisDockedFooter extends StatelessWidget {
  const AegisDockedFooter({
    required this.child,
    this.padding = const EdgeInsets.all(AegisSpacing.md),
    this.constraints,
    this.respectBottomSafeArea = true,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BoxConstraints? constraints;
  final bool respectBottomSafeArea;

  @override
  Widget build(BuildContext context) {
    final content = respectBottomSafeArea ? SafeArea(top: false, child: child) : child;
    return Container(
      constraints: constraints,
      padding: padding,
      decoration: const BoxDecoration(
        color: AegisColors.surfaceContainer,
        border: Border(top: BorderSide(color: AegisColors.outlineVariant)),
      ),
      child: content,
    );
  }
}
