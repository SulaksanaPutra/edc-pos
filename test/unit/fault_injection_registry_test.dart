import 'package:aegistill_mpos/adapters/chaos/fault_injection_registry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FaultInjectionRegistry', () {
    test('exposes exactly 15 unique ADR-0004 faults', () {
      final registry = FaultInjectionRegistry();
      addTearDown(registry.dispose);

      expect(registry.allFaults, hasLength(15));
      expect(registry.allFaults.map((f) => f.code).toSet(), hasLength(15));
      expect(registry.faultsByCategory(ChaosFaultCategory.networkAndApi), hasLength(4));
      expect(registry.faultsByCategory(ChaosFaultCategory.hardwareHal), hasLength(4));
      expect(registry.faultsByCategory(ChaosFaultCategory.ledgerAndConcurrency), hasLength(3));
      expect(registry.faultsByCategory(ChaosFaultCategory.securityAndTime), hasLength(4));
    });

    test('deterministically arms, clears, toggles, and resets faults', () async {
      final registry = FaultInjectionRegistry();
      final emissions = <Set<ChaosFaultId>>[];
      final sub = registry.changes.listen(emissions.add);
      addTearDown(() async {
        await sub.cancel();
        await registry.dispose();
      });

      expect(registry.activeCount, 0);
      expect(registry.activeFaults, isEmpty);

      registry
        ..arm(ChaosFaultId.earlyChipPull)
        ..arm(ChaosFaultId.earlyChipPull);
      expect(registry.activeCount, 1);
      expect(registry.hasEarlyChipPull, isTrue);

      registry.toggle(ChaosFaultId.forcedAppUpdateMidPayment);
      expect(registry.activeCount, 2);
      expect(registry.hasForcedAppUpdateMidPayment, isTrue);

      registry.clear(ChaosFaultId.earlyChipPull);
      expect(registry.activeCount, 1);
      expect(registry.hasEarlyChipPull, isFalse);

      registry.setArmed(ChaosFaultId.skewDeviceClock, enabled: true);
      expect(registry.hasSkewDeviceClock, isTrue);

      registry.reset();
      expect(registry.activeCount, 0);
      expect(registry.activeFaults, isEmpty);

      registry.reset();
      await Future<void>.delayed(Duration.zero);
      expect(emissions, hasLength(5));
    });

    test('every typed convenience getter matches its enum entry', () {
      final registry = FaultInjectionRegistry();
      addTearDown(registry.dispose);

      for (final fault in ChaosFaultId.values) {
        registry.arm(fault);
      }

      expect(registry.hasChargeTimeoutUnknownOutcome, isTrue);
      expect(registry.hasDuplicateRetry, isTrue);
      expect(registry.hasOutOfOrderPendingAfterPaid, isTrue);
      expect(registry.hasDelayedQrisWebhookPostExpiry, isTrue);
      expect(registry.hasEarlyChipPull, isTrue);
      expect(registry.hasMultiCardNfcClash, isTrue);
      expect(registry.hasJamPrinterPostApproval, isTrue);
      expect(registry.hasKillAppBeforeEdcAck, isTrue);
      expect(registry.hasConcurrentWalletSpendRace, isTrue);
      expect(registry.hasSplitTenderLeg2Decline, isTrue);
      expect(registry.hasEodBatchCountMismatch, isTrue);
      expect(registry.hasSkewDeviceClock, isTrue);
      expect(registry.hasRootedDeviceSimSwap, isTrue);
      expect(registry.hasMidFlightKycFreeze, isTrue);
      expect(registry.hasForcedAppUpdateMidPayment, isTrue);
      expect(registry.activeCount, 15);
    });
  });
}
