import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/routing/single_flight_nav_guard.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/boot_shift/presentation/bloc/app_bootstrap_cubit.dart';
import 'package:pos/features/boot_shift/presentation/screens/app_bootstrap_screen.dart';
import 'package:pos/features/boot_shift/presentation/widgets/sqlite_reprovision_progress_dialog.dart';
import 'package:pos/features/chaos_console/presentation/widgets/staging_chaos_cockpit.dart';
import 'package:pos/ports/master_data_sync_port.dart';

const bool kEnableChaos = !kReleaseMode && bool.fromEnvironment('ENABLE_CHAOS', defaultValue: true);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sl = await registerStagingDependencies(deferInitialSync: true);
  final navGuard = sl<SingleFlightNavGuard>();
  final masterDataSync = sl<MasterDataSyncPort>();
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
  runApp(
    PosApp(
      router: router,
      environmentLabel: 'STAGING',
      chaosEnabled: kEnableChaos,
      bootstrapBuilder: (context, onReady) => BlocProvider<AppBootstrapCubit>(
        create: (_) {
          final cubit = AppBootstrapCubit(masterDataSync: masterDataSync);
          unawaited(cubit.startBootstrap());
          return cubit;
        },
        child: AppBootstrapScreen(environmentLabel: 'STAGING', onBootstrapReady: onReady),
      ),
    ),
  );
}

class _StagingChaosRouteHost extends StatefulWidget {
  const _StagingChaosRouteHost({required this.faultRegistry, required this.masterDataSync});

  final FaultInjectionRegistry faultRegistry;
  final MasterDataSyncPort masterDataSync;

  @override
  State<_StagingChaosRouteHost> createState() => _StagingChaosRouteHostState();
}

class _StagingChaosRouteHostState extends State<_StagingChaosRouteHost> {
  final List<String> _logs = <String>['[STAGING] Chaos Cockpit ready.'];

  static const Map<String, ChaosFaultId> _faultMap = <String, ChaosFaultId>{
    'Charge Timeout': ChaosFaultId.chargeTimeoutUnknownOutcome,
    'Duplicate Retry Race': ChaosFaultId.duplicateRetry,
    'Out-of-Order PENDING after PAID': ChaosFaultId.outOfOrderPendingAfterPaid,
    'Late QRIS Webhook (+15s)': ChaosFaultId.delayedQrisWebhookPostExpiry,
    'Early Chip Pull': ChaosFaultId.earlyChipPull,
    'Multi-Card NFC Clash': ChaosFaultId.multiCardNfcClash,
    'Jam Printer Post-Approval': ChaosFaultId.jamPrinterPostApproval,
    'Kill App Before EDC Ack': ChaosFaultId.killAppBeforeEdcAck,
    'Concurrent Wallet Spend Race': ChaosFaultId.concurrentWalletSpendRace,
    'Split-Tender Leg 2 Decline': ChaosFaultId.splitTenderLeg2Decline,
    'EOD Batch Mismatch': ChaosFaultId.eodBatchCountMismatch,
    'Clock Skew +2h': ChaosFaultId.skewDeviceClock,
    'Rooted / SIM Swap Signal': ChaosFaultId.rootedDeviceSimSwap,
    'Mid-Flight KYC Freeze': ChaosFaultId.midFlightKycFreeze,
    'Forced App Update Mid-Payment': ChaosFaultId.forcedAppUpdateMidPayment,
  };

  Set<String> get _armedLabels => _faultMap.entries
      .where((entry) => widget.faultRegistry.isArmed(entry.value))
      .map((entry) => entry.key)
      .toSet();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(
        child: StagingChaosCockpit(
          armedFaults: _armedLabels,
          fsmLogLines: _logs,
          onBackToRegister: () => context.go(Routes.register),
          onToggleFault: (faultName, {required bool armed}) {
            final faultId = _faultMap[faultName];
            if (faultId == null) {
              return;
            }
            setState(() {
              widget.faultRegistry.setArmed(faultId, enabled: armed);
              _logs.add('${armed ? 'ARMED' : 'DISARMED'}: ${faultId.code}');
            });
          },
          onClearAllFaults: () {
            setState(() {
              widget.faultRegistry.reset();
              _logs.add('Cleared all faults.');
            });
          },
          onResetSandboxDb: () {
            setState(() {
              widget.faultRegistry.reset();
              _logs.add('Cleared all faults. Starting SQLite hard repopulate...');
            });
            unawaited(
              SqliteReprovisionProgressDialog.runWithProgress(
                context: context,
                masterDataSync: widget.masterDataSync,
                title: 'Repopulating Sandbox SQLite',
                action: widget.masterDataSync.hardRepopulateDatabase,
              ).then((result) {
                if (!mounted) {
                  return;
                }
                setState(() {
                  _logs.add(
                    result.succeeded
                        ? 'SQLite hard repopulated (${result.catalogItemCount} items, ${result.operatorCount} operators).'
                        : 'Hard repopulate skipped: ${result.errorMessage ?? 'offline'}',
                  );
                });
              }),
            );
          },
        ),
      ),
    );
  }
}
