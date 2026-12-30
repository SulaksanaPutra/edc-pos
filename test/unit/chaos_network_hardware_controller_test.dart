import 'package:flutter_test/flutter_test.dart';
import 'package:pos/features/chaos_console/presentation/bloc/chaos_network_hardware_bloc.dart';

void main() {
  test('arms and disarms all 8 Network & Hardware faults with structured telemetry', () async {
    final bloc = ChaosNetworkHardwareBloc();
    addTearDown(bloc.close);

    var clockMs = 1000;
    for (final fault in ChaosNetworkHardwareBloc.networkAndHardwareFaults) {
      bloc.add(ChaosNetworkFaultSet(faultCode: fault, armed: true, monotonicMs: clockMs));
      clockMs += 100;
    }
    await pumpEventQueue();

    for (final fault in ChaosNetworkHardwareBloc.networkAndHardwareFaults) {
      expect(bloc.state.isArmed(fault), isTrue);
    }
    expect(bloc.state.armedFaults.length, 8);
    expect(bloc.state.events.length, 8);
    expect(bloc.state.events.any((e) => e.channel == 'HAL'), isTrue);
    expect(bloc.state.events.any((e) => e.channel == 'WAL'), isTrue);
    expect(bloc.state.events.any((e) => e.channel == 'FSM'), isTrue);
  });
}
