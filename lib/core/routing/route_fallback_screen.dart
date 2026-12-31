import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';

class RouteFallbackScreen extends StatelessWidget {
  const RouteFallbackScreen({
    required this.routePath,
    required this.title,
    required this.subtitle,
    required this.environmentLabel,
    required this.chaosEnabled,
    required this.navGuard,
    super.key,
  });

  final String routePath;
  final String title;
  final String subtitle;
  final String environmentLabel;
  final bool chaosEnabled;
  final PaymentNavGuard navGuard;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.common;
    final routes = chaosEnabled
        ? <(String, String)>[
            (Routes.boot, strings.routeBoot),
            (Routes.register, strings.routeRegister),
            (Routes.payment, strings.routePayment),
            (Routes.receipt, strings.routeReceipt),
            (Routes.supervisor, strings.routeSupervisor),
            (Routes.chaos, 'Chaos Console'),
          ]
        : <(String, String)>[
            (Routes.boot, strings.routeBoot),
            (Routes.register, strings.routeRegister),
            (Routes.payment, strings.routePayment),
            (Routes.receipt, strings.routeReceipt),
            (Routes.supervisor, strings.routeSupervisor),
          ];

    return ListenableBuilder(
      listenable: navGuard,
      builder: (context, _) {
        final isLocked = navGuard.isLocked;
        return Scaffold(
          backgroundColor: PosColors.surface,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isTablet = PosResponsiveScaffold.isTabletWidth(constraints.maxWidth);
                final horizontalPadding = isTablet ? Spacing.pageMargin : Spacing.pageMarginMobile;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: Spacing.section,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _HeaderCard(
                            environmentLabel: environmentLabel,
                            routePath: routePath,
                            title: title,
                            subtitle: subtitle,
                            isLocked: isLocked,
                          ),
                          const SizedBox(height: Spacing.lg),
                          Material(
                            color: PosColors.surfaceContainer,
                            shape: const RoundedRectangleBorder(
                              borderRadius: Radii.cardRadius,
                              side: BorderSide(color: PosColors.outlineVariant),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(Spacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    strings.routeList,
                                    style: PosTypography.titleMd.copyWith(
                                      color: PosColors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: Spacing.md),
                                  Wrap(
                                    spacing: Spacing.sm,
                                    runSpacing: Spacing.sm,
                                    children: <Widget>[
                                      for (final entry in routes)
                                        _RouteButton(
                                          label: entry.$2,
                                          targetPath: entry.$1,
                                          isActive: entry.$1 == routePath,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.environmentLabel,
    required this.routePath,
    required this.title,
    required this.subtitle,
    required this.isLocked,
  });

  final String environmentLabel;
  final String routePath;
  final String title;
  final String subtitle;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final badgeBg = isLocked ? PosColors.warningContainer : PosColors.primaryContainer;
    final badgeFg = isLocked ? PosColors.onWarningContainer : PosColors.onPrimaryContainer;

    return Material(
      color: PosColors.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: Radii.cardRadius,
        side: BorderSide(color: PosColors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: Spacing.sm,
              runSpacing: Spacing.sm,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(color: badgeBg, borderRadius: Radii.pillRadius),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Spacing.md,
                      vertical: Spacing.xs,
                    ),
                    child: Text(
                      environmentLabel,
                      style: PosTypography.labelSm.copyWith(color: badgeFg),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: PosColors.surfaceSubtle,
                    borderRadius: Radii.pillRadius,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Spacing.md,
                      vertical: Spacing.xs,
                    ),
                    child: Text(
                      routePath,
                      style: PosTypography.monoSm.copyWith(color: PosColors.onSurfaceSubtle),
                    ),
                  ),
                ),
                if (isLocked)
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: PosColors.errorContainer,
                      borderRadius: Radii.pillRadius,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Spacing.md,
                        vertical: Spacing.xs,
                      ),
                      child: Text(
                        context.strings.common.routeLocked,
                        style: PosTypography.labelSm.copyWith(color: PosColors.onErrorContainer),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Spacing.md),
            Text(title, style: PosTypography.headlineLg.copyWith(color: PosColors.onSurface)),
            const SizedBox(height: Spacing.xs),
            Text(subtitle, style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _RouteButton extends StatelessWidget {
  const _RouteButton({required this.label, required this.targetPath, required this.isActive});

  final String label;
  final String targetPath;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    if (isActive) {
      return ElevatedButton(
        onPressed: () => context.go(targetPath),
        style: ElevatedButton.styleFrom(
          backgroundColor: PosColors.primary,
          foregroundColor: PosColors.onPrimary,
          minimumSize: const Size(48, 48),
          shape: const RoundedRectangleBorder(borderRadius: Radii.controlRadius),
        ),
        child: Text(label),
      );
    }
    return OutlinedButton(
      onPressed: () => context.go(targetPath),
      style: OutlinedButton.styleFrom(
        foregroundColor: PosColors.onSurface,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: PosColors.outline),
        shape: const RoundedRectangleBorder(borderRadius: Radii.controlRadius),
      ),
      child: Text(label),
    );
  }
}
