import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Breakpoint-aware slide-over container per docs/ui-contract.md Section 2.2.
///
/// - `width >= 900dp`: right-anchored full-height sheet (`440-480dp` width,
///   `20dp` leading corner radius, zero Material 3 surface tint).
/// - `width < 900dp`: full-screen modal route with accessible top close/back bar.
class AegisSlideOverDrawer extends StatelessWidget {
  const AegisSlideOverDrawer({
    required this.child,
    super.key,
    this.title,
    this.trailing,
    this.footer,
    this.width = defaultWidth,
    this.isBlocking = false,
    this.onClose,
    this.closeSemanticLabel = 'Close',
    this.padding = const EdgeInsets.all(AegisSpacing.lg),
  });

  static const double minDrawerWidth = 440;
  static const double maxDrawerWidth = 480;
  static const double defaultWidth = 460;
  static const double mobileHeaderMinHeight = 56;

  final Widget child;
  final String? title;
  final Widget? trailing;
  final Widget? footer;
  final double width;
  final bool isBlocking;
  final VoidCallback? onClose;
  final String closeSemanticLabel;
  final EdgeInsetsGeometry padding;

  /// Presents [AegisSlideOverDrawer] as a right-anchored sheet on tablet
  /// (`>= 900dp`) or pushes a full-screen modal route on handheld (`< 900dp`).
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    String? title,
    Widget? trailing,
    Widget? footer,
    double width = defaultWidth,
    bool isBlocking = false,
    VoidCallback? onClose,
    String closeSemanticLabel = 'Close',
    EdgeInsetsGeometry padding = const EdgeInsets.all(AegisSpacing.lg),
  }) {
    final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;
    Widget buildDrawer(BuildContext drawerContext) => AegisSlideOverDrawer(
      title: title,
      trailing: trailing,
      footer: footer,
      width: width,
      isBlocking: isBlocking,
      onClose: onClose ?? () => Navigator.of(drawerContext).maybePop(),
      closeSemanticLabel: closeSemanticLabel,
      padding: padding,
      child: child,
    );

    if (isTablet) {
      return showGeneralDialog<T>(
        context: context,
        barrierDismissible: !isBlocking,
        barrierLabel: closeSemanticLabel,
        barrierColor: AegisColors.scrim,
        transitionDuration: AegisMotion.surfaceEnter,
        pageBuilder: (dialogContext, _, _) => buildDrawer(dialogContext),
        transitionBuilder: (_, animation, _, dialogChild) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: AegisMotion.surfaceEnterCurve,
            reverseCurve: AegisMotion.surfaceExitCurve,
          );
          return SlideTransition(
            position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero).animate(curved),
            child: dialogChild,
          );
        },
      );
    }

    return Navigator.of(
      context,
    ).push<T>(MaterialPageRoute<T>(fullscreenDialog: true, builder: buildDrawer));
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;
    final handleClose = onClose ?? () => Navigator.of(context).maybePop();
    final trailingWidget = trailing;
    final footerWidget = footer;

    final header = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: mobileHeaderMinHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AegisSpacing.sm, vertical: AegisSpacing.xs),
        child: Row(
          children: [
            if (!isTablet && !isBlocking)
              IconButton(
                onPressed: handleClose,
                tooltip: closeSemanticLabel,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.arrow_back, color: AegisColors.onSurface),
              ),
            if (isTablet) const SizedBox(width: AegisSpacing.sm),
            Expanded(
              child: Text(
                title ?? '',
                style: AegisTypography.titleMd,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailingWidget != null) trailingWidget,
            if (isTablet && !isBlocking)
              IconButton(
                onPressed: handleClose,
                tooltip: closeSemanticLabel,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.close, color: AegisColors.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const Divider(height: 1, color: AegisColors.outlineVariant),
        Expanded(
          child: SingleChildScrollView(padding: padding, child: child),
        ),
        if (footerWidget != null) ...[
          const Divider(height: 1, color: AegisColors.outlineVariant),
          Padding(padding: const EdgeInsets.all(AegisSpacing.lg), child: footerWidget),
        ],
      ],
    );

    if (isTablet) {
      final clampedWidth = width.clamp(minDrawerWidth, maxDrawerWidth);
      final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
      return PopScope(
        canPop: !isBlocking,
        child: SafeArea(
          left: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: keyboardInset),
            child: Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: clampedWidth,
                height: double.infinity,
                child: Material(
                  color: AegisColors.surfaceContainer,
                  surfaceTintColor: Colors.transparent,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.horizontal(left: Radius.circular(AegisRadii.sheet)),
                    side: BorderSide(color: AegisColors.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: content,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: !isBlocking,
      child: Scaffold(
        backgroundColor: AegisColors.surfaceContainer,
        body: SafeArea(maintainBottomViewPadding: true, child: content),
      ),
    );
  }
}
