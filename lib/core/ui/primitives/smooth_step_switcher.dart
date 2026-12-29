import 'package:flutter/widgets.dart';
import 'package:pos/core/theme/tokens.dart';

class SmoothStepSwitcher extends StatelessWidget {
  const SmoothStepSwitcher({
    required this.child,
    super.key,
    this.animateSize = true,
    this.slide = true,
    this.crossfade = false,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final bool animateSize;
  final bool slide;
  final bool crossfade;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final animationsDisabled = MediaQuery.disableAnimationsOf(context);
    final duration = animationsDisabled ? Duration.zero : Motion.surfaceEnter;

    final switcher = AnimatedSwitcher(
      duration: duration,
      reverseDuration: duration,
      switchInCurve: crossfade
          ? Motion.surfaceEnterCurve
          : const Interval(0.4, 1, curve: Motion.surfaceEnterCurve),
      switchOutCurve: crossfade
          ? Motion.surfaceExitCurve
          : const Interval(0.65, 1, curve: Motion.surfaceExitCurve),
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: alignment,
        children: <Widget>[
          for (final previous in previousChildren)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(child: previous),
            ),
          if (currentChild != null) currentChild,
        ],
      ),
      transitionBuilder: (transitionChild, animation) {
        final fade = FadeTransition(opacity: animation, child: transitionChild);
        if (!slide) {
          return fade;
        }
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(animation),
          child: fade,
        );
      },
      child: child,
    );

    if (!animateSize) {
      return switcher;
    }

    return AnimatedSize(
      duration: duration,
      reverseDuration: duration,
      curve: Motion.surfaceEnterCurve,
      alignment: Alignment.topCenter,
      child: switcher,
    );
  }
}
