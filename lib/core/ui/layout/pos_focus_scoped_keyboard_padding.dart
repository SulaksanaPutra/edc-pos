import 'package:flutter/widgets.dart';
import 'package:pos/core/theme/tokens.dart';

class PosFocusScopedKeyboardPadding extends StatefulWidget {
  const PosFocusScopedKeyboardPadding({required this.child, this.enabled = true, super.key});

  final Widget child;
  final bool enabled;

  @override
  State<PosFocusScopedKeyboardPadding> createState() => _FocusScopedKeyboardPaddingState();
}

class _FocusScopedKeyboardPaddingState extends State<PosFocusScopedKeyboardPadding> {
  final FocusNode _scopeNode = FocusNode(canRequestFocus: false, skipTraversal: true);

  @override
  void dispose() {
    _scopeNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rawKeyboardInset = widget.enabled ? MediaQuery.viewInsetsOf(context).bottom : 0.0;

    return Focus(
      focusNode: _scopeNode,
      canRequestFocus: false,
      skipTraversal: true,
      child: ListenableBuilder(
        listenable: FocusManager.instance,
        builder: (context, child) {
          final bottomInset = _scopeNode.hasFocus ? rawKeyboardInset : 0.0;
          return AnimatedPadding(
            duration: Motion.stateChange,
            curve: Motion.stateChangeCurve,
            padding: EdgeInsets.only(bottom: bottomInset),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}
