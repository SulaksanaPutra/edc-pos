import 'package:aegistill_mpos/adapters/chaos/fault_injection_registry.dart';
import 'package:aegistill_mpos/adapters/hal/simulated_hal_edc_adapter.dart';
import 'package:aegistill_mpos/ports/edc_driver_port.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SimulatedHalEdcAdapter', () {
    test('streams EMV/NFC approval frames and updates batch totals', () async {
      final registry = FaultInjectionRegistry();
      addTearDown(registry.dispose);
      final sink = <String>[];
      final adapter = SimulatedHalEdcAdapter(faultRegistry: registry, telemetrySink: sink.add);

      final frames = await adapter
          .startSale(idempotencyKey: 'key-001', amountMinor: 75000)
          .toList();

      expect(frames.map((f) => f.phase).toList(), <EdcTerminalPhase>[
        EdcTerminalPhase.waitingForCard,
        EdcTerminalPhase.readingChip,
        EdcTerminalPhase.authorizing,
        EdcTerminalPhase.approved,
      ]);
      expect(frames.last.stan, '000001');
      expect(frames.last.approvalCode, 'APX-000001');
      expect(frames.last.maskedPan, '481111******1114');
      expect(frames.last.cardTokenHash, isNotNull);

      final totals = await adapter.queryBatchTotals();
      expect(totals.batchId, 'BATCH-SIM-001');
      expect(totals.transactionCount, 1);
      expect(totals.totalMinor, 75000);
      expect(await adapter.checkConnection(), isTrue);

      for (final line in adapter.telemetryLog) {
        expect(line, isNot(contains('4811111111111114')));
      }
      expect(sink, equals(adapter.telemetryLog));
    });

    test('injects NFC clash, early chip pull, hard crash, and EOD mismatch faults', () async {
      final registry = FaultInjectionRegistry();
      addTearDown(registry.dispose);
      final adapter = SimulatedHalEdcAdapter(faultRegistry: registry);

      registry.arm(ChaosFaultId.multiCardNfcClash);
      final nfcFrames = await adapter
          .startSale(idempotencyKey: 'k-nfc', amountMinor: 50000)
          .toList();
      expect(nfcFrames.last.phase, EdcTerminalPhase.nfcClash);

      registry
        ..reset()
        ..arm(ChaosFaultId.earlyChipPull);
      final pullFrames = await adapter
          .startSale(idempotencyKey: 'k-pull', amountMinor: 50000)
          .toList();
      expect(pullFrames.last.phase, EdcTerminalPhase.earlyChipPull);

      registry
        ..reset()
        ..arm(ChaosFaultId.killAppBeforeEdcAck);
      final crashFrames = await adapter
          .startSale(idempotencyKey: 'k-crash', amountMinor: 50000)
          .toList();
      expect(crashFrames.last.phase, EdcTerminalPhase.disconnected);

      registry
        ..reset()
        ..arm(ChaosFaultId.eodBatchCountMismatch);
      final totals = await adapter.queryBatchTotals();
      expect(totals.transactionCount, 1);
    });
  });
}
