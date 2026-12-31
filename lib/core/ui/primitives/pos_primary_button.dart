import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/pos_haptics.dart';

class PosPrimaryButton extends StatefulWidget {
  const PosPrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.isEnabled = true,
    this.isLoading = false,
    this.isLocked = false,
    this.isExpanded = true,
    this.enableTapGuard = true,
    this.tapGuardDuration = defaultTapGuardDuration,
    this.minHeight = 52,
    this.borderRadius,
    this.leadingIcon,
    this.semanticLabel,
  });

  static const double defaultMinHeight = 52;
  static const Duration defaultTapGuardDuration = Duration(milliseconds: 750);

  final String label;
  final VoidCallback? onPressed;
  final bool isEnabled;
  final bool isLoading;
  final bool isLocked;
  final bool isExpanded;
  final bool enableTapGuard;
  final Duration tapGuardDuration;
  final double minHeight;
  final BorderRadius? borderRadius;
  final IconData? leadingIcon;
  final String? semanticLabel;

  BorderRadius get _borderRadius => borderRadius ?? Radii.controlRadius;

  @override
  State<PosPrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PosPrimaryButton> {
  Timer? _guardTimer;
  bool _isGuarded = false;

  @override
  void dispose() {
    _guardTimer?.cancel();
    super.dispose();
  }

  void _handleTap() {
    if (_isGuarded) {
      return;
    }
    final callback = widget.onPressed;
    if (callback == null) {
      return;
    }
    if (widget.enableTapGuard) {
      _isGuarded = true;
      _guardTimer?.cancel();
      _guardTimer = Timer(widget.tapGuardDuration, () {
        if (mounted) {
          setState(() {
            _isGuarded = false;
          });
        }
      });
    }
    PosHaptics.medium();
    callback();
  }

  @override
  Widget build(BuildContext context) {
    final canInteract =
        widget.isEnabled && !widget.isLoading && !widget.isLocked && widget.onPressed != null;

    final effectiveMinHeight = widget.minHeight < PosPrimaryButton.defaultMinHeight
        ? PosPrimaryButton.defaultMinHeight
        : widget.minHeight;

    final textStyle = PosTypography.labelLg.copyWith(color: PosColors.onPrimary);

    final Widget content;
    if (widget.isLoading) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(PosColors.onPrimary),
            ),
          ),
          SizedBox(width: Spacing.sm),
          Flexible(
            child: Text(
              widget.label,
              style: textStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else if (widget.isLocked) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.lock, size: PosIconSize.md, color: PosColors.onPrimary),
          SizedBox(width: Spacing.sm),
          Flexible(
            child: Text(
              widget.label,
              style: textStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else if (widget.leadingIcon != null) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(widget.leadingIcon, size: PosIconSize.md, color: PosColors.onPrimary),
          SizedBox(width: Spacing.sm),
          Flexible(
            child: Text(
              widget.label,
              style: textStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else {
      content = Text(widget.label, style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis);
    }

    final isVisuallyMuted = !widget.isEnabled || widget.isLocked || widget.onPressed == null;
    final animationsDisabled = MediaQuery.disableAnimationsOf(context);
    final labelDuration = animationsDisabled ? Duration.zero : Motion.surfaceEnter;
    final contentKey = ValueKey<String>(
      '${widget.isLoading}|${widget.isLocked}|${widget.leadingIcon?.codePoint}|${widget.label}',
    );
    final animatedContent = AnimatedSwitcher(
      duration: labelDuration,
      reverseDuration: labelDuration,
      switchInCurve: Interval(0.4, 1, curve: Motion.surfaceEnterCurve),
      switchOutCurve: Interval(0.65, 1, curve: Motion.surfaceExitCurve),
      child: KeyedSubtree(key: contentKey, child: content),
    );

    return Semantics(
      button: true,
      enabled: canInteract,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      child: Opacity(
        opacity: isVisuallyMuted && !widget.isLoading ? 0.4 : 1,
        child: Material(
          color: PosColors.primary,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: widget._borderRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canInteract ? _handleTap : null,
            borderRadius: widget._borderRadius,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: effectiveMinHeight,
                minWidth: widget.isExpanded ? double.infinity : 48,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
                child: Center(widthFactor: widget.isExpanded ? null : 1, child: animatedContent),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
