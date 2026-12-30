import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

class PosPressScale extends StatefulWidget {
  const PosPressScale({
    required this.child,
    super.key,
    this.enabled = true,
    this.pressedScale = 0.97,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;

  @override
  State<PosPressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PosPressScale> {
  bool _pressed = false;

  void _setPressed({required bool pressed}) {
    if (!widget.enabled || _pressed == pressed) {
      return;
    }
    setState(() {
      _pressed = pressed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final animationsDisabled = MediaQuery.disableAnimationsOf(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(pressed: true),
      onPointerUp: (_) => _setPressed(pressed: false),
      onPointerCancel: (_) => _setPressed(pressed: false),
      child: AnimatedScale(
        scale: _pressed && widget.enabled ? widget.pressedScale : 1,
        duration: animationsDisabled ? Duration.zero : Motion.stateChange,
        curve: Motion.stateChangeCurve,
        child: widget.child,
      ),
    );
  }
}
