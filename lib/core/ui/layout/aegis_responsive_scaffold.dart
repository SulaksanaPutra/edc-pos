import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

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

  final Widget? topBar;

  final Widget? primaryPane;

  final Widget? secondaryPane;

  final Widget? body;

  final Widget? bottomDock;

  final bool showBottomDockOnTablet;

  final int primaryFlex;

  final int secondaryFlex;

  final double paneGap;

  final bool applyContentPadding;

  final bool? resizeToAvoidBottomInset;

  final Color backgroundColor;

  static bool isTabletWidth(double width) => width >= AegisSpacing.tabletBreakpoint;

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
