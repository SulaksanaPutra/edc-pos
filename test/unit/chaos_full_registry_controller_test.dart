import 'package:flutter_test/flutter_test.dart';
import 'package:pos/features/chaos_console/presentation/bloc/chaos_full_registry_bloc.dart';

void main() {
  test('supports all 15 fault latches, Clear All Faults, and Reset Sandbox DB', () async {
    final bloc = ChaosFullRegistryBloc();
    addTearDown(bloc.close);

    for (final code in ChaosFullRegistryBloc.all15FaultCodes) {
      bloc.add(ChaosRegistryFaultToggled(faultCode: code, armed: true));
    }
    await pumpEventQueue();
    expect(bloc.state.armedFaults.length, 15);

    bloc
      ..add(const ChaosRegistryLedgerHeadAdvanced(42))
      ..add(const ChaosRegistryAllFaultsCleared());
    await pumpEventQueue();
    expect(bloc.state.lastClearedCount, 15);
    expect(bloc.state.armedFaults, isEmpty);

    bloc
      ..add(const ChaosRegistryFaultToggled(faultCode: 'clockSkewPlus2h', armed: true))
      ..add(const ChaosRegistrySandboxReset());
    await pumpEventQueue();
    final reset = bloc.state.lastResetResult;
    expect(reset, isNotNull);
    expect(reset!.disarmedFaultCount, 1);
    expect(reset.halReset, isTrue);
    expect(reset.ledgerHeadSequence, 0);
  });
}
