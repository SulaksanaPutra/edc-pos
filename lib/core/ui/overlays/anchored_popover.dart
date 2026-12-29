import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';

class AnchoredPopover extends StatelessWidget {
  const AnchoredPopover({
    required this.anchorRect,
    required this.child,
    super.key,
    this.title,
    this.width = defaultWidth,
    this.padding = const EdgeInsets.all(Spacing.lg),
    this.onClose,
    this.closeSemanticLabel = 'Close',
  });

  static const double minPopoverWidth = 310;
  static const double maxPopoverWidth = 320;
  static const double defaultWidth = 320;
  static const double caretWidth = 14;
  static const double caretHeight = 8;
  static const double anchorGap = 4;
  static const double mobileMaxHeightFactor = 0.85;
  static const double _minPopoverHeight = 120;

  final Rect anchorRect;
  final Widget child;
  final String? title;
  final double width;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onClose;
  final String closeSemanticLabel;

  static Future<T?> present<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    String closeSemanticLabel = 'Close',
  }) {
    final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;
    if (isTablet) {
      return showGeneralDialog<T>(
        context: context,
        barrierLabel: closeSemanticLabel,
        barrierColor: Colors.transparent,
        transitionDuration: Motion.surfaceEnter,
        pageBuilder: (dialogContext, _, _) => builder(dialogContext),
        transitionBuilder: (dialogContext, animation, _, dialogChild) => _PopoverDismissBarrier(
          animation: animation,
          closeSemanticLabel: closeSemanticLabel,
          onDismiss: () => Navigator.of(dialogContext).maybePop(),
          child: FadeTransition(opacity: animation, child: dialogChild),
        ),
      );
    }

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: PosColors.scrim,
      elevation: 0,
      builder: builder,
    );
  }

  static Future<T?> show<T>({
    required BuildContext context,
    required Rect anchorRect,
    required Widget child,
    String? title,
    double width = defaultWidth,
    EdgeInsetsGeometry padding = const EdgeInsets.all(Spacing.lg),
    VoidCallback? onClose,
    String closeSemanticLabel = 'Close',
  }) {
    return present<T>(
      context: context,
      closeSemanticLabel: closeSemanticLabel,
      builder: (popoverContext) => AnchoredPopover(
        anchorRect: anchorRect,
        title: title,
        width: width,
        padding: padding,
        onClose: onClose ?? () => Navigator.of(popoverContext).maybePop(),
        closeSemanticLabel: closeSemanticLabel,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    final isTablet = viewport.width >= Spacing.tabletBreakpoint;
    final handleClose = onClose ?? () => Navigator.of(context).maybePop();

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.sm, Spacing.xs, Spacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title ?? '',
                    style: PosTypography.titleMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: handleClose,
                  tooltip: closeSemanticLabel,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(LucideIcons.x, color: PosColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        if (title != null) const Divider(height: 1, color: PosColors.outlineVariant),
        Flexible(
          child: SingleChildScrollView(padding: padding, child: child),
        ),
      ],
    );

    if (isTablet) {
      final clampedWidth = width.clamp(minPopoverWidth, maxPopoverWidth);
      const edgeMargin = Spacing.lg;
      final maxLeft = (viewport.width - clampedWidth - edgeMargin).clamp(
        edgeMargin,
        viewport.width,
      );
      final desiredLeft = anchorRect.center.dx - (clampedWidth / 2);
      final left = desiredLeft.clamp(edgeMargin, maxLeft);
      final top = (anchorRect.bottom + anchorGap).clamp(
        edgeMargin,
        (viewport.height - edgeMargin).clamp(edgeMargin, viewport.height),
      );
      final caretCenterX = (anchorRect.center.dx - left).clamp(
        Radii.card + (caretWidth / 2),
        clampedWidth - Radii.card - (caretWidth / 2),
      );
      final maxCardHeight = (viewport.height - top - caretHeight - edgeMargin).clamp(
        _minPopoverHeight,
        viewport.height,
      );

      return Stack(
        children: [
          Positioned(
            left: left,
            top: top,
            width: clampedWidth,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: () {},
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: clampedWidth,
                    height: caretHeight,
                    child: CustomPaint(
                      painter: _PopoverCaretPainter(centerX: caretCenterX, caretWidth: caretWidth),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: maxCardHeight),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: PosColors.surfaceContainer,
                        borderRadius: Radii.cardRadius,
                        border: Border.all(color: PosColors.outlineVariant),
                        boxShadow: [
                          BoxShadow(
                            color: PosColors.onSurface.withValues(alpha: 0.08),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: Radii.cardRadius,
                        child: Material(
                          color: PosColors.surfaceContainer,
                          surfaceTintColor: Colors.transparent,
                          child: body,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: viewport.width,
          maxHeight: viewport.height * mobileMaxHeightFactor,
        ),
        child: Material(
          color: PosColors.surfaceContainer,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
            side: BorderSide(color: PosColors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(top: false, child: body),
        ),
      ),
    );
  }
}

class _PopoverDismissBarrier extends StatelessWidget {
  const _PopoverDismissBarrier({
    required this.animation,
    required this.closeSemanticLabel,
    required this.onDismiss,
    required this.child,
  });

  final Animation<double> animation;
  final String closeSemanticLabel;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final isArmed = animation.status == AnimationStatus.completed;
            return IgnorePointer(
              ignoring: !isArmed,
              child: Semantics(
                label: closeSemanticLabel,
                onTap: isArmed ? onDismiss : null,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: isArmed ? onDismiss : null,
                ),
              ),
            );
          },
        ),
        child,
      ],
    );
  }
}

class _PopoverCaretPainter extends CustomPainter {
  const _PopoverCaretPainter({required this.centerX, required this.caretWidth});

  final double centerX;
  final double caretWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final halfWidth = caretWidth / 2;
    final path = Path()
      ..moveTo(centerX - halfWidth, size.height)
      ..lineTo(centerX, 0)
      ..lineTo(centerX + halfWidth, size.height)
      ..close();

    final fillPaint = Paint()
      ..color = PosColors.surfaceContainer
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = PosColors.outlineVariant
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    canvas
      ..drawPath(path, fillPaint)
      ..drawPath(
        Path()
          ..moveTo(centerX - halfWidth, size.height)
          ..lineTo(centerX, 0)
          ..lineTo(centerX + halfWidth, size.height),
        borderPaint,
      );
  }

  @override
  bool shouldRepaint(covariant _PopoverCaretPainter oldDelegate) {
    return oldDelegate.centerX != centerX || oldDelegate.caretWidth != caretWidth;
  }
}
