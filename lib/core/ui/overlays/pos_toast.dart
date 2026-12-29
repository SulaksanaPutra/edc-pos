import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/pos_haptics.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';

enum PosToastTone { success, info, warning }

final class PosToast {
  const PosToast._();

  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static void show(
    BuildContext context, {
    required String message,
    PosToastTone tone = PosToastTone.success,
    Duration duration = const Duration(milliseconds: 2200),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return;
    }

    dismiss();

    switch (tone) {
      case PosToastTone.success:
        PosHaptics.success();
      case PosToastTone.info:
        PosHaptics.tap();
      case PosToastTone.warning:
        PosHaptics.error();
    }

    final entry = OverlayEntry(
      builder: (overlayContext) => _PosToastOverlay(message: message, tone: tone),
    );

    _activeEntry = entry;
    overlay.insert(entry);
    _dismissTimer = Timer(duration, dismiss);
  }

  static void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _activeEntry?.remove();
    _activeEntry = null;
  }
}

class _PosToastOverlay extends StatelessWidget {
  const _PosToastOverlay({required this.message, required this.tone});

  final String message;
  final PosToastTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, border, foreground, icon) = switch (tone) {
      PosToastTone.success => (
        PosColors.successContainer,
        PosColors.success,
        PosColors.onSuccessContainer,
        LucideIcons.circleCheck,
      ),
      PosToastTone.info => (
        PosColors.primaryContainer,
        PosColors.primary,
        PosColors.onPrimaryContainer,
        LucideIcons.info,
      ),
      PosToastTone.warning => (
        PosColors.warningContainer,
        PosColors.warning,
        PosColors.onWarningContainer,
        LucideIcons.triangleAlert,
      ),
    };

    final animationsDisabled = MediaQuery.disableAnimationsOf(context);

    return Positioned(
      left: Spacing.lg,
      right: Spacing.lg,
      bottom: Spacing.section,
      child: IgnorePointer(
        child: SafeArea(
          top: false,
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: animationsDisabled ? 1 : 0, end: 1),
              duration: animationsDisabled ? Duration.zero : Motion.surfaceEnter,
              curve: Motion.surfaceEnterCurve,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(offset: Offset(0, (1 - value) * 14), child: child),
                );
              },
              child: Material(
                color: Colors.transparent,
                child: Semantics(
                  liveRegion: true,
                  label: message,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: background,
                      borderRadius: Radii.pillRadius,
                      border: Border.all(color: border),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Spacing.lg,
                        vertical: Spacing.sm,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          PosAnimatedIcon(
                            icon,
                            size: PosIconSize.md,
                            color: foreground,
                            entranceDelay: Duration.zero,
                          ),
                          const SizedBox(width: Spacing.sm),
                          Flexible(
                            child: Text(
                              message,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PosTypography.labelMd.copyWith(
                                color: foreground,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
