import 'package:aegistill_mpos/core/di/staging_di_registrar.dart';
import 'package:aegistill_mpos/core/routing/aegis_route_shell_screen.dart';
import 'package:aegistill_mpos/core/routing/aegis_router.dart';
import 'package:aegistill_mpos/core/routing/aegis_routes.dart';
import 'package:aegistill_mpos/core/routing/single_flight_nav_guard.dart';
import 'package:aegistill_mpos/core/ui/aegis_app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Compile-time chaos gate; defaults to true in non-release staging builds (SEC-07).
const bool kEnableChaos = !kReleaseMode && bool.fromEnvironment('ENABLE_CHAOS', defaultValue: true);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sl = await registerStagingDependencies();
  final navGuard = sl<SingleFlightNavGuard>();
  final router = createAegisRouter(
    navGuard: navGuard,
    environmentLabel: 'STAGING',
    chaosEnabled: kEnableChaos,
    chaosRouteBuilder: kEnableChaos
        ? (context) => AegisRouteShellScreen(
            routePath: AegisRoutes.chaos,
            title: 'Chaos Console',
            subtitle: 'Staging-only fault injection and telemetry route slot.',
            environmentLabel: 'STAGING',
            chaosEnabled: true,
            navGuard: navGuard,
          )
        : null,
  );
  runApp(AegisApp(router: router, environmentLabel: 'STAGING', chaosEnabled: kEnableChaos));
}
