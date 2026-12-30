import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/features/chaos_console/application/chaos_sandbox_reset_result.dart';
import 'package:pos/features/chaos_console/presentation/bloc/chaos_full_registry_event.dart';
import 'package:pos/features/chaos_console/presentation/bloc/chaos_full_registry_state.dart';

export 'package:pos/features/chaos_console/presentation/bloc/chaos_full_registry_event.dart';
export 'package:pos/features/chaos_console/presentation/bloc/chaos_full_registry_state.dart';

class ChaosFullRegistryBloc extends Bloc<ChaosFullRegistryEvent, ChaosFullRegistryState> {
  ChaosFullRegistryBloc() : super(const ChaosFullRegistryState()) {
    on<ChaosRegistryFaultToggled>(_onFaultToggled);
    on<ChaosRegistryLedgerHeadAdvanced>(_onLedgerHeadAdvanced);
    on<ChaosRegistryAllFaultsCleared>(_onAllFaultsCleared);
    on<ChaosRegistrySandboxReset>(_onSandboxReset);
  }

  static const List<String> all15FaultCodes = <String>[
    'chargeTimeout',
    'duplicateRetryRace',
    'outOfOrderPendingAfterPaid',
    'lateQrisWebhook',
    'earlyChipPull',
    'multiCardNfcClash',
    'jamPrinterPostApproval',
    'killAppBeforeEdcAck',
    'concurrentWalletSpendRace',
    'splitTenderLeg2Decline',
    'eodBatchMismatch',
    'clockSkewPlus2h',
    'rootedOrSimSwapSignal',
    'midFlightKycFreeze',
    'forcedAppUpdateMidPayment',
  ];

  void _onFaultToggled(ChaosRegistryFaultToggled event, Emitter<ChaosFullRegistryState> emit) {
    if (!all15FaultCodes.contains(event.faultCode)) {
      return;
    }
    final next = Set<String>.from(state.armedFaults);
    if (event.armed) {
      next.add(event.faultCode);
    } else {
      next.remove(event.faultCode);
    }
    emit(state.copyWith(armedFaults: Set<String>.unmodifiable(next)));
  }

  void _onLedgerHeadAdvanced(
    ChaosRegistryLedgerHeadAdvanced event,
    Emitter<ChaosFullRegistryState> emit,
  ) {
    emit(state.copyWith(ledgerHeadSequence: event.sequence));
  }

  void _onAllFaultsCleared(
    ChaosRegistryAllFaultsCleared event,
    Emitter<ChaosFullRegistryState> emit,
  ) {
    emit(state.copyWith(armedFaults: const <String>{}, lastClearedCount: state.armedFaults.length));
  }

  void _onSandboxReset(ChaosRegistrySandboxReset event, Emitter<ChaosFullRegistryState> emit) {
    final cleared = state.armedFaults.length;
    emit(
      state.copyWith(
        armedFaults: const <String>{},
        ledgerHeadSequence: 0,
        lastClearedCount: cleared,
        lastResetResult: ChaosSandboxResetResult(
          disarmedFaultCount: cleared,
          halReset: true,
          ledgerHeadSequence: 0,
        ),
      ),
    );
  }
}
