import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/di/production_di_registrar.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/ui/tenant_setup_required_app.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/boot_shift/presentation/bloc/app_bootstrap_bloc.dart';
import 'package:pos/features/boot_shift/presentation/screens/app_bootstrap_screen.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/tenants/tenant_resolver.dart';

const bool kEnableChaos = !kReleaseMode && bool.fromEnvironment('ENABLE_CHAOS');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tenant = TenantResolver.tryResolve();
  if (tenant == null) {
    debugPrint('TENANT_ID is missing or unknown: "${TenantResolver.activeTenantId}"');
    runApp(const TenantSetupRequiredApp());
    return;
  }
  final sl = await registerProductionDependencies(tenant: tenant, deferInitialSync: true);
  final masterDataSync = sl<MasterDataSyncPort>();
  await sl<LanguageSession>().load();
  final router = createPosRouter(
    navGuard: sl<PaymentNavGuard>(),
    environmentLabel: 'PRODUCTION',
    chaosEnabled: false,
    initialLocation: Routes.register,
    initialAccessMode: AccessMode.selfCheckout,
    locator: sl,
  );
  final tenantProfile = tenant.profile;
  PosTokenResolver.activate(tenantProfile.tokens);
  runApp(
    PosApp(
      router: router,
      environmentLabel: 'PRODUCTION',
      chaosEnabled: false,
      sessionContext: sl<SessionContext>(),
      masterDataSync: masterDataSync,
      title: tenantProfile.appTitle,
      copy: tenantProfile.copy,
      languageSession: sl<LanguageSession>(),
      bootstrapBuilder: (context, onReady) => BlocProvider<AppBootstrapBloc>(
        create: (_) =>
            AppBootstrapBloc(masterDataSync: masterDataSync)..add(const AppBootstrapStarted()),
        child: AppBootstrapScreen(environmentLabel: 'PRODUCTION', onBootstrapReady: onReady),
      ),
    ),
  );
}
