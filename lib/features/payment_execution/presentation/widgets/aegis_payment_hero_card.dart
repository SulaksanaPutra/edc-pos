import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Centered 540-560dp Module 03 hero card enforcing `PopScope` single-flight lock (`#59`, `UI-03`).
class AegisPaymentHeroCard extends StatelessWidget {
  const AegisPaymentHeroCard({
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
            color: AegisColors.surfaceContainer,
            surfaceTintColor: Colors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: AegisRadii.heroCardRadius,
              side: BorderSide(color: AegisColors.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(padding: const EdgeInsets.all(AegisSpacing.lg), child: child),
          ),
        ),
      ),
    );
  }
}
