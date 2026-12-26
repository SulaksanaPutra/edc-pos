import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Breakpoint-aware caret-anchored floating popover per docs/ui-contract.md 2.2.
///
/// - `width >= 900dp`: floating `#FFFFFF` card (`310-320dp` width, `16dp` radius,
///   diffused shadow, caret pointing to [anchorRect], outside-tap dismiss).
/// - `width < 900dp`: compact modal bottom sheet to eliminate horizontal clipping.
class AegisAnchoredPopover extends StatelessWidget {
  const AegisAnchoredPopover({
    required this.anchorRect,
    required this.child,
    super.key,
    this.title,
    this.width = defaultWidth,
    this.padding = const EdgeInsets.all(AegisSpacing.lg),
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

  /// Presents [AegisAnchoredPopover] anchored beneath [anchorRect] on tablet
  /// (`>= 900dp`) or as a compact modal bottom sheet on handheld (`< 900dp`).
  static Future<T?> show<T>({
    required BuildContext context,
    required Rect anchorRect,
    required Widget child,
    String? title,
    double width = defaultWidth,
    EdgeInsetsGeometry padding = const EdgeInsets.all(AegisSpacing.lg),
    VoidCallback? onClose,
    String closeSemanticLabel = 'Close',
  }) {
    final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;
    Widget buildPopover(BuildContext popoverContext) => AegisAnchoredPopover(
      anchorRect: anchorRect,
      title: title,
      width: width,
      padding: padding,
      onClose: onClose ?? () => Navigator.of(popoverContext).maybePop(),
      closeSemanticLabel: closeSemanticLabel,
      child: child,
    );

    if (isTablet) {
      return showGeneralDialog<T>(
        context: context,
        barrierDismissible: true,
        barrierLabel: closeSemanticLabel,
        barrierColor: Colors.transparent,
        transitionDuration: AegisMotion.stateChange,
        pageBuilder: (dialogContext, _, _) => buildPopover(dialogContext),
        transitionBuilder: (_, animation, _, dialogChild) =>
            FadeTransition(opacity: animation, child: dialogChild),
      );
    }

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AegisColors.scrim,
      elevation: 0,
      builder: buildPopover,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    final isTablet = viewport.width >= AegisSpacing.tabletBreakpoint;
    final handleClose = onClose ?? () => Navigator.of(context).maybePop();

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AegisSpacing.lg,
              AegisSpacing.sm,
              AegisSpacing.xs,
              AegisSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title ?? '',
                    style: AegisTypography.titleMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: handleClose,
                  tooltip: closeSemanticLabel,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(Icons.close, color: AegisColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        if (title != null) const Divider(height: 1, color: AegisColors.outlineVariant),
        Flexible(
          child: SingleChildScrollView(padding: padding, child: child),
        ),
      ],
    );

    if (isTablet) {
      final clampedWidth = width.clamp(minPopoverWidth, maxPopoverWidth);
      const edgeMargin = AegisSpacing.lg;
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
        AegisRadii.card + (caretWidth / 2),
        clampedWidth - AegisRadii.card - (caretWidth / 2),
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
                      color: AegisColors.surfaceContainer,
                      borderRadius: AegisRadii.cardRadius,
                      border: Border.all(color: AegisColors.outlineVariant),
                      boxShadow: [
                        BoxShadow(
                          color: AegisColors.onSurface.withValues(alpha: 0.08),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: AegisRadii.cardRadius,
                      child: Material(
                        color: AegisColors.surfaceContainer,
                        surfaceTintColor: Colors.transparent,
                        child: body,
                      ),
                    ),
                  ),
                ),
              ],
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
          color: AegisColors.surfaceContainer,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(AegisRadii.sheet)),
            side: BorderSide(color: AegisColors.outlineVariant),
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
      ..color = AegisColors.surfaceContainer
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = AegisColors.outlineVariant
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
