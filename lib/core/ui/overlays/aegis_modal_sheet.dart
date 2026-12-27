import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Breakpoint-aware modal container per docs/ui-contract.md Section 2.2.
///
/// - `width >= 900dp`: centered `#FFFFFF` dialog (`480-600dp` width, `20dp` radius,
///   zero Material 3 surface tint, dimmed scrim backdrop).
/// - `width < 900dp`: bottom sheet capped at `92%` viewport height with `20dp`
///   top corner radius.
///
/// Enforces both [PopScope] (`canPop: !isBlocking`) and barrier dismissal locking
/// (`barrierDismissible: !isBlocking`) for UI-03 safety.
class AegisModalSheet extends StatelessWidget {
  const AegisModalSheet({
    required this.child,
    super.key,
    this.title,
    this.leading,
    this.footer,
    this.isBlocking = false,
    this.showCloseButton = true,
    this.maxWidth = defaultMaxWidth,
    this.padding = const EdgeInsets.all(AegisSpacing.xl),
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

  /// Presents [AegisModalSheet] as a centered dialog on tablet (`>= 900dp`)
  /// or as a `92%` max-height modal bottom sheet on handheld (`< 900dp`).
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    String? title,
    Widget? leading,
    Widget? footer,
    bool isBlocking = false,
    bool showCloseButton = true,
    double maxWidth = defaultMaxWidth,
    EdgeInsetsGeometry padding = const EdgeInsets.all(AegisSpacing.xl),
    VoidCallback? onClose,
    String closeSemanticLabel = 'Close',
  }) {
    final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;
    Widget buildSheet(BuildContext sheetContext) => AegisModalSheet(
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
      return showDialog<T>(
        context: context,
        barrierDismissible: !isBlocking,
        barrierColor: AegisColors.scrim,
        builder: buildSheet,
      );
    }

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: !isBlocking,
      enableDrag: !isBlocking,
      backgroundColor: Colors.transparent,
      barrierColor: AegisColors.scrim,
      elevation: 0,
      builder: buildSheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = (viewport.height - keyboardInset).clamp(240.0, viewport.height);
    final isTablet = viewport.width >= AegisSpacing.tabletBreakpoint;
    final canShowClose = showCloseButton && !isBlocking;
    final hasHeader = title != null || leading != null || canShowClose;
    final footerWidget = footer;

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasHeader)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AegisSpacing.xl,
              AegisSpacing.lg,
              AegisSpacing.sm,
              AegisSpacing.md,
            ),
            child: Row(
              children: [
                if (leading != null) ...[
                  leading ?? const SizedBox.shrink(),
                  const SizedBox(width: AegisSpacing.md),
                ],
                Expanded(
                  child: Text(
                    title ?? '',
                    style: AegisTypography.headlineMd,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (canShowClose)
                  IconButton(
                    onPressed: onClose ?? () => Navigator.of(context).maybePop(),
                    tooltip: closeSemanticLabel,
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    icon: const Icon(Icons.close, color: AegisColors.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        if (hasHeader) const Divider(height: 1, color: AegisColors.outlineVariant),
        Flexible(
          child: SingleChildScrollView(padding: padding, child: child),
        ),
        if (footerWidget != null) ...[
          const Divider(height: 1, color: AegisColors.outlineVariant),
          Padding(padding: const EdgeInsets.all(AegisSpacing.lg), child: footerWidget),
        ],
      ],
    );

    if (isTablet) {
      final clampedWidth = maxWidth.clamp(minDialogWidth, maxDialogWidth);
      return PopScope(
        canPop: !isBlocking,
        child: AnimatedPadding(
          duration: AegisMotion.stateChange,
          curve: AegisMotion.stateChangeCurve,
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: minDialogWidth,
                maxWidth: clampedWidth,
                maxHeight: availableHeight * mobileMaxHeightFactor,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AegisSpacing.xl),
                child: Material(
                  color: AegisColors.surfaceContainer,
                  surfaceTintColor: Colors.transparent,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AegisRadii.sheetRadius,
                    side: BorderSide(color: AegisColors.outlineVariant),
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
        duration: AegisMotion.stateChange,
        curve: AegisMotion.stateChangeCurve,
        padding: EdgeInsets.only(bottom: keyboardInset),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: viewport.width,
              maxHeight: availableHeight * mobileMaxHeightFactor,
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
        ),
      ),
    );
  }
}
