import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';

class PosAnchoredPopover extends StatelessWidget {
  const PosAnchoredPopover({
    required this.anchorRect,
    required this.child,
    super.key,
    this.title,
    this.width = defaultWidth,
    this.padding,
    this.onClose,
    this.closeSemanticLabel,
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
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onClose;
  final String? closeSemanticLabel;

  static Future<T?> present<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    String? closeSemanticLabel,
    bool forceDialog = false,
    Alignment scaleAlignment = Alignment.topCenter,
    double beginScale = 0.96,
  }) {
    final isTablet = PosResponsiveScaffold.isTabletWidth(MediaQuery.sizeOf(context).width);
    if (forceDialog || isTablet) {
      return showGeneralDialog<T>(
        context: context,
        barrierLabel: closeSemanticLabel ?? context.strings.common.close,
        barrierColor: Colors.transparent,
        transitionDuration: Motion.surfaceEnter,
        pageBuilder: (dialogContext, _, _) => builder(dialogContext),
        transitionBuilder: (dialogContext, animation, _, dialogChild) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Motion.surfaceEnterCurve,
            reverseCurve: Motion.surfaceExitCurve,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              alignment: scaleAlignment,
              scale: Tween<double>(begin: beginScale, end: 1).animate(curved),
              child: dialogChild,
            ),
          );
        },
      );
    }

    return showModalBottomSheet<T>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: PosColors.scrim,
      elevation: 0,
      sheetAnimationStyle: AnimationStyle(
        duration: Motion.surfaceEnter,
        reverseDuration: Motion.surfaceExit,
        curve: Motion.surfaceEnterCurve,
        reverseCurve: Motion.surfaceExitCurve,
      ),
      builder: builder,
    );
  }

  static Future<T?> show<T>({
    required BuildContext context,
    required Rect anchorRect,
    required Widget child,
    String? title,
    double width = defaultWidth,
    EdgeInsetsGeometry? padding,
    VoidCallback? onClose,
    String? closeSemanticLabel,
  }) {
    return present<T>(
      context: context,
      closeSemanticLabel: closeSemanticLabel,
      builder: (popoverContext) => PosAnchoredPopover(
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

  EdgeInsetsGeometry get _padding => padding ?? EdgeInsets.all(Spacing.lg);

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    final isTablet = PosResponsiveScaffold.isTabletWidth(viewport.width);
    final handleClose = onClose ?? () => Navigator.of(context).maybePop();

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: EdgeInsets.fromLTRB(Spacing.lg, Spacing.sm, Spacing.xs, Spacing.sm),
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
                  tooltip: closeSemanticLabel ?? context.strings.common.close,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(LucideIcons.x, color: PosColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        if (title != null) Divider(height: 1, color: PosColors.outlineVariant),
        Flexible(
          child: SingleChildScrollView(padding: _padding, child: child),
        ),
      ],
    );

    if (isTablet) {
      final clampedWidth = width.clamp(minPopoverWidth, maxPopoverWidth);
      final edgeMargin = Spacing.lg;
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
                        color: PosColors.popover,
                        borderRadius: Radii.cardRadius,
                        border: Border.all(color: PosColors.popoverBorder),
                        boxShadow: PosShadows.popover,
                      ),
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          borderRadius: Radii.cardRadius,
                          border: Border.all(color: PosColors.popoverEdge),
                        ),
                        child: ClipRRect(
                          borderRadius: Radii.cardRadius,
                          child: Material(
                            color: PosColors.popover,
                            surfaceTintColor: Colors.transparent,
                            child: body,
                          ),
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
          color: PosColors.popover,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
            side: BorderSide(color: PosColors.popoverBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(top: false, child: body),
        ),
      ),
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
      ..color = PosColors.popover
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = PosColors.popoverBorder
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
