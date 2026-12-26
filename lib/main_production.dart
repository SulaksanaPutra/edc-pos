import 'package:aegistill_mpos/core/di/production_di_registrar.dart';
import 'package:aegistill_mpos/core/routing/aegis_router.dart';
import 'package:aegistill_mpos/core/routing/single_flight_nav_guard.dart';
import 'package:aegistill_mpos/core/ui/aegis_app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Compile-time chaos gate; strictly false in production binaries (SEC-01/SEC-07).
const bool kEnableChaos = !kReleaseMode && bool.fromEnvironment('ENABLE_CHAOS');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sl = await registerProductionDependencies();
  final router = createAegisRouter(
    navGuard: sl<SingleFlightNavGuard>(),
    environmentLabel: 'PRODUCTION',
    chaosEnabled: false,
    locator: sl,
  );
  runApp(AegisApp(router: router, environmentLabel: 'PRODUCTION', chaosEnabled: false));
}
