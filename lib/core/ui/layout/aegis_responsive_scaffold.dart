import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Breakpoint-aware app scaffold enforcing the `#F5F5F7` light canvas,
/// `SafeArea`, responsive outer page margins (`20dp` on `>= 900dp`, `16dp` on
/// `< 900dp`), tablet split-pane composition, and single-column plus optional
/// sticky bottom-dock composition on handheld devices.
class AegisResponsiveScaffold extends StatelessWidget {
  const AegisResponsiveScaffold({
    super.key,
    this.topBar,
    this.primaryPane,
    this.secondaryPane,
    this.body,
    this.bottomDock,
    this.showBottomDockOnTablet = false,
    this.primaryFlex = 3,
    this.secondaryFlex = 2,
    this.paneGap = AegisSpacing.lg,
    this.applyContentPadding = true,
    this.resizeToAvoidBottomInset,
    this.backgroundColor = AegisColors.surface,
  });

  /// Optional route-specific top bar (typically `AegisTopStatusBar`).
  final Widget? topBar;

  /// Primary pane shown on the left side of the tablet split layout, and as
  /// the fallback single-column content on handheld widths when [body] is null.
  final Widget? primaryPane;

  /// Secondary pane shown on the right side of the tablet split layout.
  final Widget? secondaryPane;

  /// Explicit single-column body used when not rendering a split-pane layout.
  final Widget? body;

  /// Optional sticky bottom dock rendered on handheld widths (and on tablet
  /// widths when [showBottomDockOnTablet] is `true`).
  final Widget? bottomDock;

  /// Whether [bottomDock] remains visible when width is `>= 900dp`.
  final bool showBottomDockOnTablet;

  /// Flex weight for [primaryPane] in split-pane tablet mode.
  final int primaryFlex;

  /// Flex weight for [secondaryPane] in split-pane tablet mode.
  final int secondaryFlex;

  /// Horizontal spacing between split panes on tablet widths.
  final double paneGap;

  /// Whether responsive outer page margins are applied around the content area.
  final bool applyContentPadding;

  /// Forwarded to [Scaffold.resizeToAvoidBottomInset].
  final bool? resizeToAvoidBottomInset;

  /// Canvas background color; defaults to [AegisColors.surface] (`#F5F5F7`).
  final Color backgroundColor;

  /// Returns `true` when [width] satisfies the tablet breakpoint (`>= 900dp`).
  static bool isTabletWidth(double width) => width >= AegisSpacing.tabletBreakpoint;

  /// Returns the canonical outer page margin for [width].
  static double pageMarginForWidth(double width) =>
      isTabletWidth(width) ? AegisSpacing.pageMargin : AegisSpacing.pageMarginMobile;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = isTabletWidth(constraints.maxWidth);
            final margin = pageMarginForWidth(constraints.maxWidth);
            final leftPane = primaryPane;
            final rightPane = secondaryPane;

            final Widget rawContent;
            if (isTablet && leftPane != null && rightPane != null) {
              rawContent = Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: primaryFlex, child: leftPane),
                  SizedBox(width: paneGap),
                  Expanded(flex: secondaryFlex, child: rightPane),
                ],
              );
            } else {
              rawContent = body ?? leftPane ?? rightPane ?? const SizedBox.shrink();
            }

            final content = applyContentPadding
                ? Padding(padding: EdgeInsets.all(margin), child: rawContent)
                : rawContent;

            final header = topBar;
            final dock = bottomDock;
            final showDock = dock != null && (!isTablet || showBottomDockOnTablet);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (header != null) header,
                Expanded(child: content),
                if (showDock) dock,
              ],
            );
          },
        ),
      ),
    );
  }
}
