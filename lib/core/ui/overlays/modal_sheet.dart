import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';

class ModalSheet extends StatelessWidget {
  const ModalSheet({
    required this.child,
    super.key,
    this.title,
    this.leading,
    this.footer,
    this.isBlocking = false,
    this.showCloseButton = true,
    this.maxWidth = defaultMaxWidth,
    this.padding = const EdgeInsets.all(Spacing.xl),
    this.onClose,
    this.closeSemanticLabel = 'Close',
  });

  static const double minDialogWidth = 480;
  static const double maxDialogWidth = 860;
  static const double defaultMaxWidth = 560;
  static const double mobileMaxHeightFactor = 0.92;

  final Widget child;
  final String? title;
  final Widget? leading;
  final Widget? footer;
  final bool isBlocking;
  final bool showCloseButton;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onClose;
  final String closeSemanticLabel;

  static const AnimationStyle _sheetAnimationStyle = AnimationStyle(
    duration: Motion.surfaceEnter,
    reverseDuration: Motion.surfaceExit,
    curve: Motion.surfaceEnterCurve,
    reverseCurve: Motion.surfaceExitCurve,
  );

  static Widget _buildDialogTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Motion.surfaceEnterCurve,
      reverseCurve: Motion.surfaceExitCurve,
    );
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
        child: child,
      ),
    );
  }

  static Future<T?> present<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isBlocking = false,
    bool barrierDismissible = false,
    String closeSemanticLabel = 'Close',
  }) {
    final allowBarrierDismiss = !isBlocking && barrierDismissible;
    final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;
    if (isTablet) {
      return showGeneralDialog<T>(
        context: context,
        barrierDismissible: allowBarrierDismiss,
        barrierLabel: closeSemanticLabel,
        barrierColor: PosColors.scrim,
        transitionDuration: Motion.surfaceEnter,
        pageBuilder: (dialogContext, _, _) => builder(dialogContext),
        transitionBuilder: _buildDialogTransition,
      );
    }

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: allowBarrierDismiss,
      enableDrag: allowBarrierDismiss,
      backgroundColor: Colors.transparent,
      barrierColor: PosColors.scrim,
      elevation: 0,
      sheetAnimationStyle: _sheetAnimationStyle,
      builder: builder,
    );
  }

  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    String? title,
    Widget? leading,
    Widget? footer,
    bool isBlocking = false,
    bool barrierDismissible = false,
    bool showCloseButton = true,
    double maxWidth = defaultMaxWidth,
    EdgeInsetsGeometry padding = const EdgeInsets.all(Spacing.xl),
    VoidCallback? onClose,
    String closeSemanticLabel = 'Close',
  }) {
    final allowBarrierDismiss = !isBlocking && barrierDismissible;
    final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;
    Widget buildSheet(BuildContext sheetContext) => ModalSheet(
      title: title,
      leading: leading,
      footer: footer,
      isBlocking: isBlocking,
      showCloseButton: showCloseButton,
      maxWidth: maxWidth,
      padding: padding,
      onClose: onClose ?? () => Navigator.of(sheetContext).maybePop(),
      closeSemanticLabel: closeSemanticLabel,
      child: child,
    );

    if (isTablet) {
      return showGeneralDialog<T>(
        context: context,
        barrierDismissible: allowBarrierDismiss,
        barrierLabel: closeSemanticLabel,
        barrierColor: PosColors.scrim,
        transitionDuration: Motion.surfaceEnter,
        pageBuilder: (dialogContext, _, _) => buildSheet(dialogContext),
        transitionBuilder: _buildDialogTransition,
      );
    }

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: allowBarrierDismiss,
      enableDrag: allowBarrierDismiss,
      backgroundColor: Colors.transparent,
      barrierColor: PosColors.scrim,
      elevation: 0,
      sheetAnimationStyle: _sheetAnimationStyle,
      builder: buildSheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = (viewport.height - keyboardInset).clamp(240.0, viewport.height);
    final isTablet = viewport.width >= Spacing.tabletBreakpoint;
    final canShowClose = showCloseButton && !isBlocking;
    final hasHeader = title != null || leading != null || canShowClose;
    final footerWidget = footer;

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasHeader)
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.xl, Spacing.lg, Spacing.sm, Spacing.md),
            child: Row(
              children: [
                if (leading != null) ...[
                  leading ?? const SizedBox.shrink(),
                  const SizedBox(width: Spacing.md),
                ],
                Expanded(
                  child: Text(
                    title ?? '',
                    style: PosTypography.headlineMd,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (canShowClose)
                  IconButton(
                    onPressed: onClose ?? () => Navigator.of(context).maybePop(),
                    tooltip: closeSemanticLabel,
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    icon: const Icon(LucideIcons.x, color: PosColors.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        if (hasHeader) const Divider(height: 1, color: PosColors.outlineVariant),
        Flexible(
          child: SingleChildScrollView(padding: padding, child: child),
        ),
        if (footerWidget != null) ...[
          const Divider(height: 1, color: PosColors.outlineVariant),
          Padding(padding: const EdgeInsets.all(Spacing.lg), child: footerWidget),
        ],
      ],
    );

    if (isTablet) {
      final clampedWidth = maxWidth.clamp(minDialogWidth, maxDialogWidth);
      return PopScope(
        canPop: !isBlocking,
        child: AnimatedPadding(
          duration: Motion.stateChange,
          curve: Motion.stateChangeCurve,
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: minDialogWidth,
                maxWidth: clampedWidth,
                maxHeight: availableHeight * mobileMaxHeightFactor,
              ),
              child: Padding(
                padding: const EdgeInsets.all(Spacing.xl),
                child: Material(
                  color: PosColors.surfaceContainer,
                  surfaceTintColor: Colors.transparent,
                  shape: const RoundedRectangleBorder(
                    borderRadius: Radii.sheetRadius,
                    side: BorderSide(color: PosColors.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: body,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: !isBlocking,
      child: AnimatedPadding(
        duration: Motion.stateChange,
        curve: Motion.stateChangeCurve,
        padding: EdgeInsets.only(bottom: keyboardInset),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: viewport.width,
              maxHeight: availableHeight * mobileMaxHeightFactor,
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
        ),
      ),
    );
  }
}
