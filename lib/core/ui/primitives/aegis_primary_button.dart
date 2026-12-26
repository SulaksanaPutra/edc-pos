import 'dart:async';

import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Pure UI primary action button (`#0071E3` fill, `#FFFFFF` `labelLg` text,
/// explicit `minHeight >= 52dp` floor) per docs/ui-contract.md Section 2.1.
///
/// Supports `enabled`, `disabled` (40% opacity), `isLoading` (18dp spinner),
/// `isLocked` (leading lock icon + disabled), and an optional 750ms
/// single-flight tap guard.
class AegisPrimaryButton extends StatefulWidget {
  const AegisPrimaryButton({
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
    this.borderRadius = AegisRadii.controlRadius,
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
  final BorderRadius borderRadius;
  final IconData? leadingIcon;
  final String? semanticLabel;

  @override
  State<AegisPrimaryButton> createState() => _AegisPrimaryButtonState();
}

class _AegisPrimaryButtonState extends State<AegisPrimaryButton> {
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
    callback();
  }

  @override
  Widget build(BuildContext context) {
    final canInteract =
        widget.isEnabled && !widget.isLoading && !widget.isLocked && widget.onPressed != null;

    final effectiveMinHeight = widget.minHeight < AegisPrimaryButton.defaultMinHeight
        ? AegisPrimaryButton.defaultMinHeight
        : widget.minHeight;

    final textStyle = AegisTypography.labelLg.copyWith(color: AegisColors.onPrimary);

    final Widget content;
    if (widget.isLoading) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AegisColors.onPrimary),
            ),
          ),
          const SizedBox(width: AegisSpacing.sm),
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
          const Icon(Icons.lock_outline, size: 18, color: AegisColors.onPrimary),
          const SizedBox(width: AegisSpacing.sm),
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
          Icon(widget.leadingIcon, size: 18, color: AegisColors.onPrimary),
          const SizedBox(width: AegisSpacing.sm),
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

    return Semantics(
      button: true,
      enabled: canInteract,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      child: Opacity(
        opacity: isVisuallyMuted && !widget.isLoading ? 0.4 : 1,
        child: Material(
          color: AegisColors.primary,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: widget.borderRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canInteract ? _handleTap : null,
            borderRadius: widget.borderRadius,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: effectiveMinHeight,
                minWidth: widget.isExpanded ? double.infinity : 48,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AegisSpacing.lg,
                  vertical: AegisSpacing.md,
                ),
                child: Center(widthFactor: widget.isExpanded ? null : 1, child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
