import 'dart:async';

import 'package:aegistill_mpos/core/di/production_di_registrar.dart';
import 'package:aegistill_mpos/core/routing/aegis_router.dart';
import 'package:aegistill_mpos/core/routing/aegis_routes.dart';
import 'package:aegistill_mpos/core/routing/single_flight_nav_guard.dart';
import 'package:aegistill_mpos/core/ui/aegis_app.dart';
import 'package:aegistill_mpos/domain/enums/access_mode.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/app_bootstrap_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/screens/app_bootstrap_screen.dart';
import 'package:aegistill_mpos/ports/master_data_sync_port.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Compile-time chaos gate; strictly false in production binaries (SEC-01/SEC-07).
const bool kEnableChaos = !kReleaseMode && bool.fromEnvironment('ENABLE_CHAOS');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sl = await registerProductionDependencies(deferInitialSync: true);
  final masterDataSync = sl<MasterDataSyncPort>();
  final router = createAegisRouter(
    navGuard: sl<SingleFlightNavGuard>(),
    environmentLabel: 'PRODUCTION',
    chaosEnabled: false,
    initialLocation: AegisRoutes.register,
    initialAccessMode: AccessMode.selfCheckout,
    locator: sl,
  );
  runApp(
    AegisApp(
      router: router,
      environmentLabel: 'PRODUCTION',
      chaosEnabled: false,
      bootstrapBuilder: (context, onReady) => BlocProvider<AppBootstrapCubit>(
        create: (_) {
          final cubit = AppBootstrapCubit(masterDataSync: masterDataSync);
          unawaited(cubit.startBootstrap());
          return cubit;
        },
        child: AppBootstrapScreen(environmentLabel: 'PRODUCTION', onBootstrapReady: onReady),
      ),
    ),
  );
}
