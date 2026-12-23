import 'package:aegistill_mpos/app/aegis_app.dart';
import 'package:aegistill_mpos/app/di/staging_di_registrar.dart';
import 'package:aegistill_mpos/app/navigation/aegis_route_shell_screen.dart';
import 'package:aegistill_mpos/app/navigation/aegis_router.dart';
import 'package:aegistill_mpos/app/navigation/aegis_routes.dart';
import 'package:aegistill_mpos/app/navigation/single_flight_nav_guard.dart';
import 'package:flutter/widgets.dart';

/// Compile-time chaos gate; defaults to true in staging builds.
const bool kEnableChaos = bool.fromEnvironment('ENABLE_CHAOS', defaultValue: true);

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
