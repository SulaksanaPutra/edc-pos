import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/ui/tenant_setup_required_app.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/boot_shift/presentation/bloc/app_bootstrap_bloc.dart';
import 'package:pos/features/boot_shift/presentation/screens/app_bootstrap_screen.dart';
import 'package:pos/features/boot_shift/presentation/widgets/sqlite_reprovision_progress_dialog.dart';
import 'package:pos/features/chaos_console/presentation/bloc/staging_chaos_cockpit_bloc.dart';
import 'package:pos/features/chaos_console/presentation/screens/staging_chaos_cockpit_screen.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/tenants/tenant_resolver.dart';

const bool kEnableChaos = !kReleaseMode && bool.fromEnvironment('ENABLE_CHAOS', defaultValue: true);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tenant = TenantResolver.tryResolve();
  if (tenant == null) {
    debugPrint('TENANT_ID is missing or unknown: "${TenantResolver.activeTenantId}"');
    runApp(const TenantSetupRequiredApp());
    return;
  }
  final sl = await registerStagingDependencies(tenant: tenant, deferInitialSync: true);
  final navGuard = sl<PaymentNavGuard>();
  final masterDataSync = sl<MasterDataSyncPort>();
  await sl<LanguageSession>().load();
  final router = createPosRouter(
    navGuard: navGuard,
    environmentLabel: 'STAGING',
    chaosEnabled: kEnableChaos,
    initialLocation: Routes.register,
    initialAccessMode: AccessMode.selfCheckout,
    locator: sl,
    chaosRouteBuilder: kEnableChaos
        ? (context) => _StagingChaosRouteHost(
            faultRegistry: sl<FaultInjectionRegistry>(),
            masterDataSync: masterDataSync,
          )
        : null,
  );
  final tenantProfile = tenant.profile;
  PosTokenResolver.activate(tenantProfile.tokens);
  runApp(
    PosApp(
      router: router,
      environmentLabel: 'STAGING',
      chaosEnabled: kEnableChaos,
      sessionContext: sl<SessionContext>(),
      masterDataSync: masterDataSync,
      title: tenantProfile.appTitle,
      copy: tenantProfile.copy,
      languageSession: sl<LanguageSession>(),
      bootstrapBuilder: (context, onReady) => BlocProvider<AppBootstrapBloc>(
        create: (_) =>
            AppBootstrapBloc(masterDataSync: masterDataSync)..add(const AppBootstrapStarted()),
        child: AppBootstrapScreen(environmentLabel: 'STAGING', onBootstrapReady: onReady),
      ),
    ),
  );
}

class _StagingChaosRouteHost extends StatelessWidget {
  const _StagingChaosRouteHost({required this.faultRegistry, required this.masterDataSync});

  final FaultInjectionRegistry faultRegistry;
  final MasterDataSyncPort masterDataSync;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<StagingChaosCockpitBloc>(
      create: (_) => StagingChaosCockpitBloc(faultRegistry: faultRegistry),
      child: BlocBuilder<StagingChaosCockpitBloc, StagingChaosCockpitState>(
        builder: (context, state) {
          final bloc = context.read<StagingChaosCockpitBloc>();
          return Theme(
            data: Theme.of(context).withStrings(PosStrings.english),
            child: Scaffold(
              backgroundColor: PosColors.surface,
              body: SafeArea(
                child: StagingChaosCockpitScreen(
                  armedFaults: state.armedFaults,
                  fsmLogLines: state.logLines,
                  onBackToRegister: () => context.go(Routes.register),
                  onToggleFault: (faultName, {required bool armed}) {
                    bloc.add(StagingChaosFaultToggled(faultName: faultName, armed: armed));
                  },
                  onClearAllFaults: () {
                    bloc.add(const StagingChaosAllFaultsCleared());
                  },
                  onResetSandboxDb: () {
                    bloc.add(const StagingChaosSandboxResetStarted());
                    unawaited(
                      SqliteReprovisionProgressDialog.runWithProgress(
                        context: context,
                        masterDataSync: masterDataSync,
                        title: 'Repopulating Sandbox SQLite',
                        action: masterDataSync.hardRepopulateDatabase,
                      ).then((result) {
                        if (bloc.isClosed) {
                          return;
                        }
                        bloc.add(
                          StagingChaosLogAppended(
                            result.succeeded
                                ? 'SQLite hard repopulated (${result.catalogItemCount} items, ${result.operatorCount} operators).'
                                : 'Hard repopulate skipped: ${result.errorMessage ?? 'offline'}',
                          ),
                        );
                      }),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
