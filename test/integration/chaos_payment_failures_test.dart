import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/application/boot_recovery_phase.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_status.dart';
import 'package:pos/features/payment_execution/application/edc_cancel_status.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:pos/features/payment_execution/application/split_payment_closure.dart';
import 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_bloc.dart';

import 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_bloc.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/chaos_store.dart';

void main() {
  late ChaosStore store;

  setUp(() async => store = await ChaosStore.open());

  test('FM-01: power loss during a card payment is found and settled after restart', () async {
    store.faults.arm(ChaosFaultId.killAppBeforeEdcAck);
    store.startCard(48000);
    await store.settle();
    await store.losePowerAndRestart();
    expect(await store.bookedSales(), zeroIdr);
    expect((await store.checkUnfinishedPayments()).phase, BootRecoveryPhase.inquiryFailed);

    final leg = (await store.wal.getUnresolvedLegs()).single;
    expect(leg.fsmState, PaymentLegState.inFlight);
    await store.letBankTakeMoneyFor(leg);
    expect((await store.checkUnfinishedPayments()).phase, BootRecoveryPhase.resolved);
    expect(await store.wal.getUnresolvedLegs(), isEmpty);
    expect(await store.bookedSales(), const Money(48000, idr));
  });

  test('FM-02: a QR payment that times out is settled once by asking the bank', () async {
    store.faults.arm(ChaosFaultId.chargeTimeoutUnknownOutcome);
    final bloc = store.startQris(25000);
    await store.settle();
    expect(bloc.state.isSettled, isFalse);
    expect((await store.checkUnfinishedPayments()).phase, BootRecoveryPhase.inquiryFailed);
    expect(await store.bookedSales(), zeroIdr);

    final leg = (await store.wal.getUnresolvedLegs()).single;
    store.gateway.emitLateQrisSettlement(leg.gatewayIntentId ?? '');
    expect((await store.checkUnfinishedPayments()).phase, BootRecoveryPhase.resolved);
    expect(await store.bookedSales(), const Money(25000, idr));
    expect(
      (await store.gateway.fetchClearingSummary('BATCH-SIM-001')).qrisWalletTotalMinor,
      const Money(25000, idr),
    );
  });

  test('FM-03: a late "pending" message cannot undo a paid payment', () async {
    final bloc = store.startCard(48000);
    await store.settle();
    await store.finishCard(bloc.state);
    final order = (await store.orders()).single;
    final paid = (await store.wal.getLegsForOrder(order.id)).single;
    expect(paid.fsmState, PaymentLegState.paid);
    expect(
      PaymentLegFsm.canTransition(
        current: paid.fsmState,
        next: PaymentLegState.inFlight,
        currentSeq: paid.serverEventSeq,
        incomingSeq: paid.serverEventSeq + 1,
      ),
      isFalse,
    );
  });

  test('FM-04: tapping charge twice charges the card once', () async {
    final bloc = store.startCard(48000)..add(const EdcPaymentExecutionSaleStarted());
    await store.settle();
    expect(bloc.state.isApproved, isTrue);
    expect((await store.edc.queryBatchTotals()).totalMinor, const Money(48000, idr));
    await store.finishCard(bloc.state);
    expect(await store.bookedSales(), const Money(48000, idr));
  });

  test('FM-04: asking for a QR twice makes one code', () async {
    store.faults.arm(ChaosFaultId.delayedQrisWebhookPostExpiry);
    store.startQris(25000).add(const QrisPaymentExecutionAuthorizationStarted());
    await store.settle();
    expect(await store.orders(), hasLength(1));
  });

  test('FM-05: parts already paid go to a supervisor when the last one is declined', () async {
    store.faults.arm(ChaosFaultId.splitTenderLeg2Decline);
    final split = await store.runSplit('ord-split', <TenderType>[
      TenderType.edcCard,
      TenderType.qris,
      TenderType.virtualAccount,
    ]);
    expect(split.status, CheckoutSagaStatus.failed);
    await store.closeSplit('ord-split');

    expect((await store.wal.getOrderById('ord-split'))?.status, OrderStatus.cancelled);
    expect(await store.wal.getUnresolvedLegs(), isEmpty);
    expect(await store.bookedSales(), zeroIdr);
    expect((await store.edc.queryBatchTotals()).transactionCount, 1);
    expect(
      (await store.wal.getOpenExceptions()).map((review) => review.paymentLegId),
      unorderedEquals(<String>['ord-split-leg-0', 'ord-split-leg-1']),
    );
  });

  test('FM-05: a QR the customer already paid goes to a supervisor when the rest fails', () async {
    store.faults.arm(ChaosFaultId.splitTenderLeg2Decline);
    await store.runSplit('ord-split', <TenderType>[TenderType.qris, TenderType.virtualAccount]);
    await store.closeSplit('ord-split');

    expect((await store.wal.getOrderById('ord-split'))?.status, OrderStatus.cancelled);
    expect((await store.wal.getOpenExceptions()).single.paymentLegId, 'ord-split-leg-0');
    expect(await store.bookedSales(), zeroIdr);
  });

  test('FM-05: power loss while the customer pays a split QR is settled after restart', () async {
    store.faults.arm(ChaosFaultId.delayedQrisWebhookPostExpiry);
    final split = await store.runSplitUntilPowerLoss('ord-split', <TenderType>[
      TenderType.cash,
      TenderType.qris,
    ]);
    expect(split.paymentCode, isNotNull);
    expect((await store.wal.getUnresolvedLegs()).single.gatewayIntentId, isNotNull);
    await store.checkUnfinishedPayments();
    expect(await store.wal.getUnresolvedLegs(), isEmpty);
    expect(await store.closeSplit('ord-split'), SplitPaymentClosure.cancelled);
    expect((await store.wal.getOpenExceptions()).single.paymentLegId, 'ord-split-leg-0');
    expect(await store.wal.getOpenSplitOrderIds(), isEmpty);
  });

  test('FM-05: a split interrupted by power loss is closed after restart', () async {
    store.faults.arm(ChaosFaultId.splitTenderLeg2Decline);
    await store.runSplit('ord-split', <TenderType>[TenderType.qris, TenderType.virtualAccount]);
    await store.losePowerAndRestart();
    for (final orderId in await store.wal.getOpenSplitOrderIds()) {
      expect(await store.closeSplit(orderId), isNot(SplitPaymentClosure.unconfirmed));
    }
    expect(await store.wal.getOpenSplitOrderIds(), isEmpty);
    expect(await store.wal.getUnresolvedLegs(), isEmpty);
  });

  test('FM-09: a card terminal unplugged before the sale never charges', () async {
    store.edc.setDisconnected(disconnected: true);
    final bloc = store.startCard(48000);
    await store.settle();
    expect(bloc.state.isApproved, isFalse);
    expect(bloc.state.terminalErrorMessage, isNotNull);

    bloc.add(const EdcPaymentExecutionSaleCancelled());
    await store.settle();
    expect(bloc.state.cancelStatus, EdcCancelStatus.cancelled);
    expect((await store.orders()).single.status, OrderStatus.cancelled);
    expect((await store.edc.queryBatchTotals()).transactionCount, 0);
  });

  test('FM-13: changing the device time does not change how long a QR is valid', () async {
    store.faults.arm(ChaosFaultId.delayedQrisWebhookPostExpiry);
    final bloc = store.startQris(25000);
    await store.settle();
    store.clock.jumpWallClockMs(-86400000);
    await store.settle();
    expect(bloc.state.isExpired, isFalse);
    expect(bloc.state.remainingTtlMs, QrisExpiryGuard.qrTtlMs);
    store.clock.advanceMs(QrisExpiryGuard.qrTtlMs);
    await store.settle();
    expect(bloc.state.isExpired, isTrue);
  });

  test('FM-14: a customer who scans too late is not lost', () async {
    store.faults.arm(ChaosFaultId.delayedQrisWebhookPostExpiry);
    final bloc = store.startQris(25000);
    await store.settle();
    store.clock.advanceMs(QrisExpiryGuard.qrTtlMs + 1000);
    await store.settle();
    expect(bloc.state.isExpired, isTrue);
    expect(bloc.state.isSettled, isFalse);
    store.gateway.emitLateQrisSettlement(bloc.state.gatewayIntentId ?? '');
    await store.settle();
    expect(bloc.state.isSettled, isTrue);
  });
}
