import 'package:aegistill_mpos/app/navigation/aegis_routes.dart';
import 'package:aegistill_mpos/app/navigation/single_flight_nav_guard.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Accessible light-mode route shell rendered by the foundation GoRouter table.
class AegisRouteShellScreen extends StatelessWidget {
  const AegisRouteShellScreen({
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
  final SingleFlightNavGuard navGuard;

  @override
  Widget build(BuildContext context) {
    final routes = chaosEnabled
        ? const <(String, String)>[
            (AegisRoutes.boot, 'Boot'),
            (AegisRoutes.register, 'Register'),
            (AegisRoutes.payment, 'Payment'),
            (AegisRoutes.receipt, 'Receipt'),
            (AegisRoutes.supervisor, 'Supervisor'),
            (AegisRoutes.chaos, 'Chaos Console'),
          ]
        : const <(String, String)>[
            (AegisRoutes.boot, 'Boot'),
            (AegisRoutes.register, 'Register'),
            (AegisRoutes.payment, 'Payment'),
            (AegisRoutes.receipt, 'Receipt'),
            (AegisRoutes.supervisor, 'Supervisor'),
          ];

    return ListenableBuilder(
      listenable: navGuard,
      builder: (context, _) {
        final isLocked = navGuard.isLocked;
        return Scaffold(
          backgroundColor: AegisColors.surface,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isTablet = constraints.maxWidth >= AegisSpacing.tabletBreakpoint;
                final horizontalPadding = isTablet
                    ? AegisSpacing.pageMargin
                    : AegisSpacing.pageMarginMobile;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: AegisSpacing.section,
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
                            phaseLabel: navGuard.phase.label,
                          ),
                          const SizedBox(height: AegisSpacing.lg),
                          Material(
                            color: AegisColors.surfaceContainer,
                            shape: const RoundedRectangleBorder(
                              borderRadius: AegisRadii.cardRadius,
                              side: BorderSide(color: AegisColors.outlineVariant),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(AegisSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Navigation Routes',
                                    style: AegisTypography.titleMd.copyWith(
                                      color: AegisColors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: AegisSpacing.md),
                                  Wrap(
                                    spacing: AegisSpacing.sm,
                                    runSpacing: AegisSpacing.sm,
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
    required this.phaseLabel,
  });

  final String environmentLabel;
  final String routePath;
  final String title;
  final String subtitle;
  final bool isLocked;
  final String phaseLabel;

  @override
  Widget build(BuildContext context) {
    final badgeBg = isLocked ? AegisColors.warningContainer : AegisColors.primaryContainer;
    final badgeFg = isLocked ? AegisColors.onWarningContainer : AegisColors.onPrimaryContainer;

    return Material(
      color: AegisColors.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: AegisRadii.cardRadius,
        side: BorderSide(color: AegisColors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AegisSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: AegisSpacing.sm,
              runSpacing: AegisSpacing.sm,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(color: badgeBg, borderRadius: AegisRadii.pillRadius),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AegisSpacing.md,
                      vertical: AegisSpacing.xs,
                    ),
                    child: Text(
                      environmentLabel,
                      style: AegisTypography.labelSm.copyWith(color: badgeFg),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AegisColors.surfaceSubtle,
                    borderRadius: AegisRadii.pillRadius,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AegisSpacing.md,
                      vertical: AegisSpacing.xs,
                    ),
                    child: Text(
                      routePath,
                      style: AegisTypography.monoSm.copyWith(color: AegisColors.onSurfaceSubtle),
                    ),
                  ),
                ),
                if (isLocked)
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AegisColors.errorContainer,
                      borderRadius: AegisRadii.pillRadius,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AegisSpacing.md,
                        vertical: AegisSpacing.xs,
                      ),
                      child: Text(
                        'LOCKED: $phaseLabel',
                        style: AegisTypography.labelSm.copyWith(
                          color: AegisColors.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AegisSpacing.md),
            Text(title, style: AegisTypography.headlineLg.copyWith(color: AegisColors.onSurface)),
            const SizedBox(height: AegisSpacing.xs),
            Text(
              subtitle,
              style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
            ),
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
          backgroundColor: AegisColors.primary,
          foregroundColor: AegisColors.onPrimary,
          minimumSize: const Size(48, 48),
          shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
        ),
        child: Text(label),
      );
    }
    return OutlinedButton(
      onPressed: () => context.go(targetPath),
      style: OutlinedButton.styleFrom(
        foregroundColor: AegisColors.onSurface,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: AegisColors.outline),
        shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
      ),
      child: Text(label),
    );
  }
}
