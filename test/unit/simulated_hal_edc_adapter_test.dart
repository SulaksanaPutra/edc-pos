import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/edc/simulated_hal_edc_adapter.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/edc_driver_port.dart';

import 'support/store_money_fixtures.dart';

void main() {
  group('SimulatedHalEdcAdapter', () {
    test('streams EMV/NFC approval frames and updates batch totals', () async {
      final registry = FaultInjectionRegistry();
      addTearDown(registry.dispose);
      final sink = <String>[];
      final adapter = SimulatedHalEdcAdapter(
        currency: idr,
        faultRegistry: registry,
        telemetrySink: sink.add,
      );

      final frames = await adapter
          .startSale(idempotencyKey: 'key-001', amountMinor: const Money(75000, idr))
          .toList();

      expect(frames.map((f) => f.phase).toList(), <EdcTerminalPhase>[
        EdcTerminalPhase.waitingForCard,
        EdcTerminalPhase.readingChip,
        EdcTerminalPhase.authorizing,
        EdcTerminalPhase.approved,
      ]);
      expect(frames.last.stan, '000001');
      expect(frames.last.approvalCode, 'apx-000001');
      expect(frames.last.maskedPan, '481111******1114');
      expect(frames.last.cardTokenHash, isNotNull);

      final totals = await adapter.queryBatchTotals();
      expect(totals.batchId, 'BATCH-SIM-001');
      expect(totals.transactionCount, 1);
      expect(totals.totalMinor, const Money(75000, idr));
      expect(await adapter.checkConnection(), isTrue);

      for (final line in adapter.telemetryLog) {
        expect(line, isNot(contains('4811111111111114')));
      }
      expect(sink, equals(adapter.telemetryLog));
    });

    test('injects NFC clash, early chip pull, hard crash, and EOD mismatch faults', () async {
      final registry = FaultInjectionRegistry();
      addTearDown(registry.dispose);
      final adapter = SimulatedHalEdcAdapter(currency: idr, faultRegistry: registry);

      registry.arm(ChaosFaultId.multiCardNfcClash);
      final nfcFrames = await adapter
          .startSale(idempotencyKey: 'k-nfc', amountMinor: const Money(50000, idr))
          .toList();
      expect(nfcFrames.last.phase, EdcTerminalPhase.nfcClash);

      registry
        ..reset()
        ..arm(ChaosFaultId.earlyChipPull);
      final pullFrames = await adapter
          .startSale(idempotencyKey: 'k-pull', amountMinor: const Money(50000, idr))
          .toList();
      expect(pullFrames.last.phase, EdcTerminalPhase.earlyChipPull);

      registry
        ..reset()
        ..arm(ChaosFaultId.killAppBeforeEdcAck);
      final crashFrames = await adapter
          .startSale(idempotencyKey: 'k-crash', amountMinor: const Money(50000, idr))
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
