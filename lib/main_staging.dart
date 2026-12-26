import 'package:aegistill_mpos/core/di/staging_di_registrar.dart';
import 'package:aegistill_mpos/core/routing/aegis_router.dart';
import 'package:aegistill_mpos/core/routing/aegis_routes.dart';
import 'package:aegistill_mpos/core/routing/single_flight_nav_guard.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/aegis_app.dart';
import 'package:aegistill_mpos/core/utils/fault_injection_registry.dart';
import 'package:aegistill_mpos/features/chaos_console/presentation/widgets/staging_chaos_cockpit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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
    locator: sl,
    chaosRouteBuilder: kEnableChaos
        ? (context) => _StagingChaosRouteHost(faultRegistry: sl<FaultInjectionRegistry>())
        : null,
  );
  runApp(AegisApp(router: router, environmentLabel: 'STAGING', chaosEnabled: kEnableChaos));
}

class _StagingChaosRouteHost extends StatefulWidget {
  const _StagingChaosRouteHost({required this.faultRegistry});

  final FaultInjectionRegistry faultRegistry;

  @override
  State<_StagingChaosRouteHost> createState() => _StagingChaosRouteHostState();
}

class _StagingChaosRouteHostState extends State<_StagingChaosRouteHost> {
  final Set<String> _armedFaults = <String>{};
  final List<String> _logs = <String>['[STAGING] Chaos Cockpit ready.'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AegisColors.surface,
      body: SafeArea(
        child: StagingChaosCockpit(
          armedFaults: _armedFaults,
          fsmLogLines: _logs,
          onBackToRegister: () => context.go(AegisRoutes.register),
          onToggleFault: (faultName, {required bool armed}) {
            setState(() {
              if (armed) {
                _armedFaults.add(faultName);
                _logs.add('ARMED: $faultName');
              } else {
                _armedFaults.remove(faultName);
                _logs.add('DISARMED: $faultName');
              }
            });
          },
          onClearAllFaults: () {
            setState(() {
              _armedFaults.clear();
              widget.faultRegistry.reset();
              _logs.add('Cleared all faults.');
            });
          },
          onResetSandboxDb: () {
            setState(() {
              _armedFaults.clear();
              widget.faultRegistry.reset();
              _logs.add('Sandbox DB reset requested.');
            });
          },
        ),
      ),
    );
  }
}
