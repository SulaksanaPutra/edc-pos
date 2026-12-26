import 'package:aegistill_mpos/features/chaos_console/application/chaos_full_registry_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('supports all 15 fault latches, Clear All Faults, and Reset Sandbox DB', () {
    final registry = ChaosFullRegistryController();
    for (final code in ChaosFullRegistryController.all15FaultCodes) {
      expect(registry.toggleFault(code, armed: true), isTrue);
    }
    expect(registry.armedFaults.length, 15);
    registry.advanceLedgerHead(42);

    final cleared = registry.clearAllFaults();
    expect(cleared, 15);
    expect(registry.armedFaults, isEmpty);

    registry.toggleFault('clockSkewPlus2h', armed: true);
    final reset = registry.resetSandboxDb();
    expect(reset.disarmedFaultCount, 1);
    expect(reset.seedProfile, 'Kala Roastery');
    expect(reset.halReset, isTrue);
    expect(reset.ledgerHeadSequence, 0);
  });
}
