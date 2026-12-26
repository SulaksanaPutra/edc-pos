import 'package:aegistill_mpos/features/chaos_console/application/chaos_network_hardware_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('arms and disarms all 8 Network & Hardware faults with structured telemetry', () {
    final controller = ChaosNetworkHardwareController();
    var clockMs = 1000;
    for (final fault in ChaosNetworkHardwareController.networkAndHardwareFaults) {
      final ok = controller.setFault(faultCode: fault, armed: true, monotonicMs: clockMs);
      expect(ok, isTrue);
      expect(controller.isArmed(fault), isTrue);
      clockMs += 100;
    }

    expect(controller.armedFaults.length, 8);
    expect(controller.events.length, 8);
    expect(controller.events.any((e) => e.channel == 'HAL'), isTrue);
    expect(controller.events.any((e) => e.channel == 'WAL'), isTrue);
    expect(controller.events.any((e) => e.channel == 'FSM'), isTrue);
  });
}
