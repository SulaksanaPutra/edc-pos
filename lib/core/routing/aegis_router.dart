import 'package:aegistill_mpos/core/routing/aegis_app_route_hosts.dart';
import 'package:aegistill_mpos/core/routing/aegis_route_shell_screen.dart';
import 'package:aegistill_mpos/core/routing/aegis_routes.dart';
import 'package:aegistill_mpos/core/routing/single_flight_nav_guard.dart';
import 'package:aegistill_mpos/domain/enums/access_mode.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

/// Builds the guarded AegisTill GoRouter skeleton.
///
/// The `/chaos` route is mounted strictly when [chaosEnabled] is true and a
/// [chaosRouteBuilder] is supplied by the staging entrypoint (SEC-01).
GoRouter createAegisRouter({
  required SingleFlightNavGuard navGuard,
  required String environmentLabel,
  required bool chaosEnabled,
  String initialLocation = AegisRoutes.boot,
  AccessMode initialAccessMode = AccessMode.cashierAdmin,
  WidgetBuilder? chaosRouteBuilder,
  GetIt? locator,
}) {
  final coordinator = AegisAppRouteCoordinator(initialAccessMode: initialAccessMode);
  final routes = <RouteBase>[
    GoRoute(
      path: AegisRoutes.boot,
      builder: (context, state) => locator != null
          ? BootRouteHost(locator: locator, coordinator: coordinator)
          : AegisRouteShellScreen(
              routePath: AegisRoutes.boot,
              title: 'Pre-Flight Boot',
              subtitle: 'Terminal integrity, dual clock, and WAL recovery bootstrap.',
              environmentLabel: environmentLabel,
              chaosEnabled: chaosEnabled,
              navGuard: navGuard,
            ),
    ),
    GoRoute(
      path: AegisRoutes.register,
      builder: (context, state) => locator != null
          ? RegisterRouteHost(
              locator: locator,
              coordinator: coordinator,
              chaosEnabled: chaosEnabled,
            )
          : AegisRouteShellScreen(
              routePath: AegisRoutes.register,
              title: 'Register',
              subtitle: 'Catalog selection, cart management, and checkout launcher.',
              environmentLabel: environmentLabel,
              chaosEnabled: chaosEnabled,
              navGuard: navGuard,
            ),
    ),
    GoRoute(
      path: AegisRoutes.payment,
      builder: (context, state) => locator != null
          ? PaymentRouteHost(locator: locator, coordinator: coordinator)
          : AegisRouteShellScreen(
              routePath: AegisRoutes.payment,
              title: 'Payment',
              subtitle: 'Single-flight guarded payment leg orchestration.',
              environmentLabel: environmentLabel,
              chaosEnabled: chaosEnabled,
              navGuard: navGuard,
            ),
    ),
    GoRoute(
      path: AegisRoutes.receipt,
      builder: (context, state) => locator != null
          ? ReceiptRouteHost(locator: locator, coordinator: coordinator)
          : AegisRouteShellScreen(
              routePath: AegisRoutes.receipt,
              title: 'Receipt',
              subtitle: 'Verified receipt summary, reprint, and offline queue status.',
              environmentLabel: environmentLabel,
              chaosEnabled: chaosEnabled,
              navGuard: navGuard,
            ),
    ),
    GoRoute(
      path: AegisRoutes.supervisor,
      builder: (context, state) => locator != null
          ? SupervisorRouteHost(locator: locator, coordinator: coordinator)
          : AegisRouteShellScreen(
              routePath: AegisRoutes.supervisor,
              title: 'Supervisor Console',
              subtitle: 'Shift sessions, exceptions, and end-of-day reconciliation.',
              environmentLabel: environmentLabel,
              chaosEnabled: chaosEnabled,
              navGuard: navGuard,
            ),
    ),
  ];

  if (chaosEnabled && chaosRouteBuilder != null) {
    routes.add(
      GoRoute(path: AegisRoutes.chaos, builder: (context, state) => chaosRouteBuilder(context)),
    );
  }

  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: navGuard,
    redirect: navGuard.redirect,
    routes: routes,
    errorBuilder: (context, state) => AegisRouteShellScreen(
      routePath: state.uri.toString(),
      title: 'Route Not Available',
      subtitle: 'The requested route is not registered in this build flavor.',
      environmentLabel: environmentLabel,
      chaosEnabled: chaosEnabled,
      navGuard: navGuard,
    ),
  );
}
