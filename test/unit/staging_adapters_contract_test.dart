import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/gateway/sandbox_payment_gateway_adapter.dart';
import 'package:pos/adapters/gateway/simulated_connectivity_adapter.dart';
import 'package:pos/adapters/security/simulated_attestation_adapter.dart';
import 'package:pos/adapters/security/staging_process_lifecycle_adapter.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';

import 'support/store_money_fixtures.dart';

void main() {
  group('SandboxPaymentGatewayAdapter', () {
    test('deduplicates idempotent authorize calls and tracks clearing totals', () async {
      final registry = FaultInjectionRegistry();
      final gateway = SandboxPaymentGatewayAdapter(
        currency: idr,
        faultRegistry: registry,
        clock: FakeDualClock(),
      );

      const req = GatewayPaymentRequest(
        idempotencyKey: 'idem-001',
        orderId: 'ord-1',
        paymentLegId: 'leg-1',
        tenderType: TenderType.edcCard,
        amountMinor: Money(50000, idr),
      );

      final first = await gateway.authorize(req);
      final retry = await gateway.authorize(req);
      expect(first.state, PaymentLegState.paid);
      expect(retry.gatewayIntentId, first.gatewayIntentId);
      expect(gateway.duplicateRetryCount, 1);

      final summary = await gateway.fetchClearingSummary('BATCH-SIM-001');
      expect(summary.cardTotalMinor, const Money(50000, idr));

      registry.arm(ChaosFaultId.eodBatchCountMismatch);
      final mismatched = await gateway.fetchClearingSummary('BATCH-SIM-001');
      expect(mismatched.cardTotalMinor, const Money(51000, idr));

      await gateway.dispose();
      await registry.dispose();
    });

    test('injects timeout, split-leg-2 decline, and late QRIS webhook deterministically', () async {
      final registry = FaultInjectionRegistry();
      final gateway = SandboxPaymentGatewayAdapter(
        currency: idr,
        faultRegistry: registry,
        clock: FakeDualClock(),
      );

      registry.arm(ChaosFaultId.chargeTimeoutUnknownOutcome);
      final timedOut = await gateway.authorize(
        const GatewayPaymentRequest(
          idempotencyKey: 'idem-timeout',
          orderId: 'ord-2',
          paymentLegId: 'leg-1',
          tenderType: TenderType.edcCard,
          amountMinor: Money(25000, idr),
        ),
      );
      expect(timedOut.state, PaymentLegState.unknownTimeout);

      registry
        ..clear(ChaosFaultId.chargeTimeoutUnknownOutcome)
        ..arm(ChaosFaultId.delayedQrisWebhookPostExpiry);
      final pendingQr = await gateway.authorize(
        const GatewayPaymentRequest(
          idempotencyKey: 'idem-qris',
          orderId: 'ord-3',
          paymentLegId: 'leg-1',
          tenderType: TenderType.qris,
          amountMinor: Money(32000, idr),
        ),
      );
      expect(pendingQr.state, PaymentLegState.inFlight);

      gateway.emitLateQrisSettlement(pendingQr.gatewayIntentId ?? '');
      final settled = await gateway.queryStatus(idempotencyKey: 'idem-qris');
      expect(settled.state, PaymentLegState.paid);
      expect(gateway.emittedWebhooks.last.isLatePostExpiry, isTrue);

      await gateway.dispose();
      await registry.dispose();
    });
  });

  group('SimulatedAttestation, SimulatedConnectivity & StagingProcessLifecycle', () {
    test('attestation reflects rooted/SIM-swap, clock skew, and KYC freeze faults', () async {
      final registry = FaultInjectionRegistry();
      final attestation = SimulatedAttestationAdapter(
        faultRegistry: registry,
        clock: FakeDualClock(),
      );

      final clean = await attestation.verifyIntegrity();
      expect(clean.isDeviceTrusted, isTrue);
      expect(await attestation.verifySupervisorOverrideQr('POS-OVR.SUP1'), isTrue);

      registry.arm(ChaosFaultId.skewDeviceClock);
      final skewed = await attestation.verifyIntegrity();
      expect(skewed.deviceClockDriftMs, 7200000);

      registry.arm(ChaosFaultId.rootedDeviceSimSwap);
      final rooted = await attestation.verifyIntegrity();
      expect(rooted.isDeviceTrusted, isFalse);
      expect(rooted.isSimBound, isFalse);
      expect(await attestation.verifySupervisorOverrideQr('POS-OVR.SUP1'), isFalse);

      await attestation.dispose();
      await registry.dispose();
    });

    test('connectivity toggles deterministically and lifecycle invokes restart callback', () async {
      final connectivity = SimulatedConnectivityAdapter();
      final states = <ConnectivityState>[];
      final sub = connectivity.statusStream.listen(states.add);

      expect(await connectivity.currentStatus(), ConnectivityState.online);
      connectivity.toggle();
      expect(await connectivity.currentStatus(), ConnectivityState.offline);
      connectivity.setConnectivity(ConnectivityState.online);
      await Future<void>.delayed(Duration.zero);
      expect(states, <ConnectivityState>[ConnectivityState.offline, ConnectivityState.online]);
      await sub.cancel();
      await connectivity.dispose();

      var restarted = false;
      final lifecycle = StagingProcessLifecycleAdapter(
        onRestart: () {
          restarted = true;
        },
      );
      await lifecycle.triggerCrashAndRestart();
      expect(restarted, isTrue);
      expect(lifecycle.restartCount, 1);
      await lifecycle.dispose();
    });
  });
}
