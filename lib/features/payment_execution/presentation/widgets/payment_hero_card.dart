import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

class PaymentHeroCard extends StatelessWidget {
  const PaymentHeroCard({
    required this.child,
    super.key,
    this.isNavigationLocked = false,
    this.onPopBlocked,
    this.maxWidth = 540,
  });

  final Widget child;
  final bool isNavigationLocked;
  final VoidCallback? onPopBlocked;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isNavigationLocked,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isNavigationLocked) {
          onPopBlocked?.call();
        }
      },
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Material(
            color: PosColors.surfaceContainer,
            surfaceTintColor: Colors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: Radii.heroCardRadius,
              side: BorderSide(color: PosColors.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(padding: const EdgeInsets.all(Spacing.lg), child: child),
          ),
        ),
      ),
    );
  }
}
