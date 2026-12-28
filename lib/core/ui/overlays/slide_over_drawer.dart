import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';

class SlideOverDrawer extends StatelessWidget {
  const SlideOverDrawer({
    required this.child,
    super.key,
    this.title,
    this.trailing,
    this.footer,
    this.width = defaultWidth,
    this.isBlocking = false,
    this.onClose,
    this.closeSemanticLabel = 'Close',
    this.padding = const EdgeInsets.all(Spacing.lg),
    this.fillViewport = false,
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
  final bool fillViewport;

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
    EdgeInsetsGeometry padding = const EdgeInsets.all(Spacing.lg),
    bool fillViewport = false,
  }) {
    final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;
    Widget buildDrawer(BuildContext drawerContext) => SlideOverDrawer(
      title: title,
      trailing: trailing,
      footer: footer,
      width: width,
      isBlocking: isBlocking,
      onClose: onClose ?? () => Navigator.of(drawerContext).maybePop(),
      closeSemanticLabel: closeSemanticLabel,
      padding: padding,
      fillViewport: fillViewport,
      child: child,
    );

    if (isTablet) {
      return showGeneralDialog<T>(
        context: context,
        barrierDismissible: !isBlocking,
        barrierLabel: closeSemanticLabel,
        barrierColor: PosColors.scrim,
        transitionDuration: Motion.surfaceEnter,
        pageBuilder: (dialogContext, _, _) => buildDrawer(dialogContext),
        transitionBuilder: (_, animation, _, dialogChild) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Motion.surfaceEnterCurve,
            reverseCurve: Motion.surfaceExitCurve,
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
    final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;
    final handleClose = onClose ?? () => Navigator.of(context).maybePop();
    final trailingWidget = trailing;
    final footerWidget = footer;

    final header = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: mobileHeaderMinHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: Spacing.xs),
        child: Row(
          children: [
            if (!isTablet && !isBlocking)
              IconButton(
                onPressed: handleClose,
                tooltip: closeSemanticLabel,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(LucideIcons.arrowLeft, color: PosColors.onSurface),
              ),
            if (isTablet) const SizedBox(width: Spacing.sm),
            Expanded(
              child: Text(
                title ?? '',
                style: PosTypography.titleMd,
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
                icon: const Icon(LucideIcons.x, color: PosColors.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const Divider(height: 1, color: PosColors.outlineVariant),
        Expanded(
          child: fillViewport
              ? LayoutBuilder(
                  builder: (context, constraints) {
                    final resolvedPadding = padding.resolve(Directionality.of(context));
                    final minHeight = (constraints.maxHeight - resolvedPadding.vertical).clamp(
                      0.0,
                      double.infinity,
                    );
                    return SingleChildScrollView(
                      padding: resolvedPadding,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: minHeight),
                        child: child,
                      ),
                    );
                  },
                )
              : SingleChildScrollView(padding: padding, child: child),
        ),
        if (footerWidget != null) ...[
          const Divider(height: 1, color: PosColors.outlineVariant),
          Padding(padding: const EdgeInsets.all(Spacing.lg), child: footerWidget),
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
                  color: PosColors.surfaceContainer,
                  surfaceTintColor: Colors.transparent,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.horizontal(left: Radius.circular(Radii.sheet)),
                    side: BorderSide(color: PosColors.outlineVariant),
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
        backgroundColor: PosColors.surfaceContainer,
        body: SafeArea(maintainBottomViewPadding: true, child: content),
      ),
    );
  }
}
