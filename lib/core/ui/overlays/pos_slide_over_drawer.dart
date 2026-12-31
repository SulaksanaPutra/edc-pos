import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';

class PosSlideOverDrawer extends StatelessWidget {
  const PosSlideOverDrawer({
    required this.child,
    super.key,
    this.title,
    this.trailing,
    this.footer,
    this.width = defaultWidth,
    this.isBlocking = false,
    this.onClose,
    this.closeSemanticLabel,
    this.padding = const EdgeInsets.all(Spacing.lg),
    this.fillViewport = false,
  });

  static const double minDrawerWidth = 440;
  static const double maxDrawerWidth = 480;
  static const double defaultWidth = 460;
  static const double mobileHeaderMinHeight = 56;
  static const Duration _enterDuration = Duration(milliseconds: 320);
  static const Duration _exitDuration = Duration(milliseconds: 280);

  final Widget child;
  final String? title;
  final Widget? trailing;
  final Widget? footer;
  final double width;
  final bool isBlocking;
  final VoidCallback? onClose;
  final String? closeSemanticLabel;
  final EdgeInsetsGeometry padding;
  final bool fillViewport;

  static Widget _buildSlideTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Motion.surfaceEnterCurve,
      reverseCurve: Curves.easeInOutCubic,
    );
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero).animate(curved),
      child: child,
    );
  }

  static Future<T?> present<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    String? closeSemanticLabel,
    bool useRootNavigator = true,
  }) {
    final isTablet = PosResponsiveScaffold.isTabletWidth(MediaQuery.sizeOf(context).width);
    if (isTablet) {
      return showGeneralDialog<T>(
        context: context,
        useRootNavigator: useRootNavigator,
        barrierLabel: closeSemanticLabel ?? context.strings.common.close,
        barrierColor: PosColors.scrim,
        transitionDuration: _enterDuration,
        pageBuilder: (dialogContext, _, _) => builder(dialogContext),
        transitionBuilder: _buildSlideTransition,
      );
    }

    return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
      PageRouteBuilder<T>(
        fullscreenDialog: true,
        transitionDuration: _enterDuration,
        reverseTransitionDuration: _exitDuration,
        pageBuilder: (routeContext, _, _) => builder(routeContext),
        transitionsBuilder: _buildSlideTransition,
      ),
    );
  }

  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    String? title,
    Widget? trailing,
    Widget? footer,
    double width = defaultWidth,
    bool isBlocking = false,
    VoidCallback? onClose,
    String? closeSemanticLabel,
    EdgeInsetsGeometry padding = const EdgeInsets.all(Spacing.lg),
    bool fillViewport = false,
  }) {
    return present<T>(
      context: context,
      closeSemanticLabel: closeSemanticLabel,
      builder: (drawerContext) => PosSlideOverDrawer(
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = PosResponsiveScaffold.isTabletWidth(MediaQuery.sizeOf(context).width);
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
                tooltip: closeSemanticLabel ?? context.strings.common.close,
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
                tooltip: closeSemanticLabel ?? context.strings.common.close,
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
          child: AnimatedPadding(
            duration: Motion.stateChange,
            curve: Motion.stateChangeCurve,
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
