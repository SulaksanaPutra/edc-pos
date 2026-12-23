import 'package:aegistill_mpos/app/aegis_app.dart';
import 'package:aegistill_mpos/app/di/production_di_registrar.dart';
import 'package:aegistill_mpos/app/navigation/aegis_router.dart';
import 'package:aegistill_mpos/app/navigation/single_flight_nav_guard.dart';
import 'package:flutter/widgets.dart';

/// Compile-time chaos gate; strictly false in production binaries (SEC-01).
const bool kEnableChaos = bool.fromEnvironment('ENABLE_CHAOS');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sl = await registerProductionDependencies();
  final router = createAegisRouter(
    navGuard: sl<SingleFlightNavGuard>(),
    environmentLabel: 'PRODUCTION',
    chaosEnabled: false,
  );
  runApp(AegisApp(router: router, environmentLabel: 'PRODUCTION', chaosEnabled: false));
}
