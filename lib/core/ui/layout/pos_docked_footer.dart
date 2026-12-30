import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

class PosDockedFooter extends StatelessWidget {
  const PosDockedFooter({
    required this.child,
    this.padding = const EdgeInsets.all(Spacing.md),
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
        color: PosColors.surfaceContainer,
        border: Border(top: BorderSide(color: PosColors.outlineVariant)),
      ),
      child: content,
    );
  }
}
