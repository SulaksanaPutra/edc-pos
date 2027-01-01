import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/boot_route_host.dart';
import 'package:pos/core/routing/hosts/payment_route_host.dart';
import 'package:pos/core/routing/hosts/receipt_route_host.dart';
import 'package:pos/core/routing/hosts/register_route_host.dart';
import 'package:pos/core/routing/hosts/reseller_sales_route_host.dart';
import 'package:pos/core/routing/hosts/supervisor_route_host.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/route_fallback_screen.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/ports/wal_repository_port.dart';

GoRouter createPosRouter({
  required PaymentNavGuard navGuard,
  required String environmentLabel,
  required bool chaosEnabled,
  String initialLocation = Routes.boot,
  AccessMode initialAccessMode = AccessMode.cashierAdmin,
  WidgetBuilder? chaosRouteBuilder,
  GetIt? locator,
}) {
  final wal = locator != null && locator.isRegistered<WalRepositoryPort>()
      ? locator<WalRepositoryPort>()
      : null;
  final sessionContext = locator != null && locator.isRegistered<SessionContext>()
      ? locator<SessionContext>()
      : SessionContext(walRepository: wal);
  final coordinator = AppRouteCoordinator(
    initialAccessMode: initialAccessMode,
    sessionContext: sessionContext,
    languageSession: locator != null && locator.isRegistered<LanguageSession>()
        ? locator<LanguageSession>()
        : null,
  );
  final routes = <RouteBase>[
    GoRoute(
      path: Routes.boot,
      builder: (context, state) => locator != null
          ? BootRouteHost(locator: locator, coordinator: coordinator)
          : RouteFallbackScreen(
              routePath: Routes.boot,
              title: context.strings.common.routeBoot,
              environmentLabel: environmentLabel,
              chaosEnabled: chaosEnabled,
              navGuard: navGuard,
            ),
    ),
    GoRoute(
      path: Routes.register,
      builder: (context, state) => locator != null
          ? RegisterRouteHost(
              locator: locator,
              coordinator: coordinator,
              chaosEnabled: chaosEnabled,
            )
          : RouteFallbackScreen(
              routePath: Routes.register,
              title: context.strings.common.routeRegister,
              environmentLabel: environmentLabel,
              chaosEnabled: chaosEnabled,
              navGuard: navGuard,
            ),
    ),
    GoRoute(
      path: Routes.payment,
      builder: (context, state) => locator != null
          ? PaymentRouteHost(locator: locator, coordinator: coordinator)
          : RouteFallbackScreen(
              routePath: Routes.payment,
              title: context.strings.common.routePayment,
              environmentLabel: environmentLabel,
              chaosEnabled: chaosEnabled,
              navGuard: navGuard,
            ),
    ),
    GoRoute(
      path: Routes.receipt,
      builder: (context, state) => locator != null
          ? ReceiptRouteHost(locator: locator, coordinator: coordinator)
          : RouteFallbackScreen(
              routePath: Routes.receipt,
              title: context.strings.common.routeReceipt,
              environmentLabel: environmentLabel,
              chaosEnabled: chaosEnabled,
              navGuard: navGuard,
            ),
    ),
    GoRoute(
      path: Routes.supervisor,
      builder: (context, state) => locator != null
          ? SupervisorRouteHost(locator: locator, coordinator: coordinator)
          : RouteFallbackScreen(
              routePath: Routes.supervisor,
              title: context.strings.common.routeSupervisor,
              environmentLabel: environmentLabel,
              chaosEnabled: chaosEnabled,
              navGuard: navGuard,
            ),
    ),
    GoRoute(
      path: Routes.resellerSales,
      builder: (context, state) => switch ((locator, coordinator.resellerSession)) {
        (final GetIt sl, final ResellerSession session) => ResellerSalesRouteHost(
          locator: sl,
          session: session,
        ),
        (_, null) || (null, _) => RouteFallbackScreen(
          routePath: Routes.resellerSales,
          title: context.strings.reseller.mySales,
          environmentLabel: environmentLabel,
          chaosEnabled: chaosEnabled,
          navGuard: navGuard,
        ),
      },
    ),
  ];

  if (chaosEnabled && chaosRouteBuilder != null) {
    routes.add(
      GoRoute(path: Routes.chaos, builder: (context, state) => chaosRouteBuilder(context)),
    );
  }

  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: navGuard,
    redirect: (context, state) =>
        navGuard.redirect(context, state) ??
        coordinator.evaluateAccessRedirect(state.matchedLocation),
    routes: routes,
    errorBuilder: (context, state) => RouteFallbackScreen(
      routePath: state.uri.toString(),
      title: context.strings.common.routeUnavailable,
      subtitle: context.strings.common.routeUnavailableMessage,
      environmentLabel: environmentLabel,
      chaosEnabled: chaosEnabled,
      navGuard: navGuard,
    ),
  );
}
