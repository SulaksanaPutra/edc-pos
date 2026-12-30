import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/features/chaos_console/presentation/bloc/staging_chaos_cockpit_event.dart';
import 'package:pos/features/chaos_console/presentation/bloc/staging_chaos_cockpit_state.dart';

export 'package:pos/features/chaos_console/presentation/bloc/staging_chaos_cockpit_event.dart';
export 'package:pos/features/chaos_console/presentation/bloc/staging_chaos_cockpit_state.dart';

class StagingChaosCockpitBloc extends Bloc<StagingChaosCockpitEvent, StagingChaosCockpitState> {
  StagingChaosCockpitBloc({required FaultInjectionRegistry faultRegistry})
    : _faultRegistry = faultRegistry,
      super(StagingChaosCockpitState(armedFaults: _readArmedLabels(faultRegistry))) {
    on<StagingChaosFaultToggled>(_onFaultToggled);
    on<StagingChaosAllFaultsCleared>(_onAllFaultsCleared);
    on<StagingChaosSandboxResetStarted>(_onSandboxResetStarted);
    on<StagingChaosLogAppended>(_onLogAppended);
  }

  final FaultInjectionRegistry _faultRegistry;

  static const Map<String, ChaosFaultId> faultMap = <String, ChaosFaultId>{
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

  static Set<String> _readArmedLabels(FaultInjectionRegistry faultRegistry) {
    return faultMap.entries
        .where((entry) => faultRegistry.isArmed(entry.value))
        .map((entry) => entry.key)
        .toSet();
  }

  void _onFaultToggled(StagingChaosFaultToggled event, Emitter<StagingChaosCockpitState> emit) {
    final faultId = faultMap[event.faultName];
    if (faultId == null) {
      return;
    }
    _faultRegistry.setArmed(faultId, enabled: event.armed);
    final nextLogs = List<String>.from(state.logLines)
      ..add('${event.armed ? 'ARMED' : 'DISARMED'}: ${faultId.code}');
    emit(
      StagingChaosCockpitState(
        armedFaults: Set<String>.unmodifiable(_readArmedLabels(_faultRegistry)),
        logLines: List<String>.unmodifiable(nextLogs),
      ),
    );
  }

  void _onAllFaultsCleared(
    StagingChaosAllFaultsCleared event,
    Emitter<StagingChaosCockpitState> emit,
  ) {
    _faultRegistry.reset();
    final nextLogs = List<String>.from(state.logLines)..add('Cleared all faults.');
    emit(StagingChaosCockpitState(logLines: List<String>.unmodifiable(nextLogs)));
  }

  void _onSandboxResetStarted(
    StagingChaosSandboxResetStarted event,
    Emitter<StagingChaosCockpitState> emit,
  ) {
    _faultRegistry.reset();
    final nextLogs = List<String>.from(state.logLines)
      ..add('Cleared all faults. Starting SQLite hard repopulate...');
    emit(StagingChaosCockpitState(logLines: List<String>.unmodifiable(nextLogs)));
  }

  void _onLogAppended(StagingChaosLogAppended event, Emitter<StagingChaosCockpitState> emit) {
    final nextLogs = List<String>.from(state.logLines)..add(event.line);
    emit(
      StagingChaosCockpitState(
        armedFaults: state.armedFaults,
        logLines: List<String>.unmodifiable(nextLogs),
      ),
    );
  }
}
