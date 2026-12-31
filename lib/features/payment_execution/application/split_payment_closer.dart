import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_ledger_writer.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_progress.dart';
import 'package:pos/features/payment_execution/application/split_payment_closure.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class SplitPaymentCloser {
  const SplitPaymentCloser({
    required WalRepositoryPort walRepository,
    required PaymentGatewayPort paymentGateway,
    required DualClock dualClock,
    required Money cashRoundingStep,
  }) : _walRepository = walRepository,
       _paymentGateway = paymentGateway,
       _dualClock = dualClock,
       _cashRoundingStep = cashRoundingStep;

  final WalRepositoryPort _walRepository;
  final PaymentGatewayPort _paymentGateway;
  final DualClock _dualClock;
  final Money _cashRoundingStep;

  Future<SplitPaymentClosure> close(String orderId) async {
    final order = await _walRepository.getOrderById(orderId);
    if (order == null || order.status != OrderStatus.locked) {
      return SplitPaymentClosure.notOpen;
    }
    final legs = List<PaymentLeg>.of(await _walRepository.getLegsForOrder(orderId))
      ..sort((a, b) => a.legIndex.compareTo(b.legIndex));
    if (legs.any((leg) => _isUnconfirmed(leg.fsmState))) {
      return SplitPaymentClosure.unconfirmed;
    }
    final entries = await _walRepository.getLedgerEntriesForOrder(orderId);
    final progress = CheckoutSagaProgress(
      order: order,
      legs: legs,
      entries: entries,
      lastHash: entries.isEmpty ? LedgerJournalEngine.genesisHash : entries.last.entryHash,
      walRepository: _walRepository,
      ledgerWriter: CheckoutSagaLedgerWriter(
        walRepository: _walRepository,
        cashRoundingStep: _cashRoundingStep,
      ),
    );
    await _saveMissingRecords(progress);
    if (progress.legs.every((leg) => leg.fsmState.isCollected)) {
      final areHoldsConfirmed = await _commitHolds(progress);
      if (!areHoldsConfirmed) return SplitPaymentClosure.unconfirmed;
      if (progress.isFullyPaid) {
        await _walRepository.markOrderPaid(_nextVersion(order, OrderStatus.paid));
        return SplitPaymentClosure.completed;
      }
    }
    return _cancel(progress);
  }

  static bool _isUnconfirmed(PaymentLegState state) =>
      state == PaymentLegState.inFlight ||
      state == PaymentLegState.unknownTimeout ||
      state == PaymentLegState.compensating;

  Future<void> _saveMissingRecords(CheckoutSagaProgress progress) async {
    for (var i = 0; i < progress.legs.length; i++) {
      if (progress.legs[i].fsmState.isCollected) {
        await progress.saveLeg(i, createdAtServerMs: _dualClock.serverSyncedMs);
      }
    }
  }

  Future<bool> _commitHolds(CheckoutSagaProgress progress) async {
    for (var i = 0; i < progress.legs.length; i++) {
      final leg = progress.legs[i];
      if (leg.fsmState != PaymentLegState.held) continue;
      final result = await _paymentGateway.commitHold(
        gatewayIntentId: leg.gatewayIntentId ?? leg.idempotencyKey,
        idempotencyKey: '${leg.idempotencyKey}-commit',
      );
      if (result.state == PaymentLegState.paid) {
        await _saveTransition(progress, i, PaymentLegState.paid, result);
      } else if (!_isRefused(result.state)) {
        return false;
      }
    }
    return true;
  }

  Future<SplitPaymentClosure> _cancel(CheckoutSagaProgress progress) async {
    var areHoldsReleased = true;
    for (var i = 0; i < progress.legs.length; i++) {
      if (progress.legs[i].fsmState == PaymentLegState.initiated) {
        await _saveTransition(progress, i, PaymentLegState.expired);
      } else if (progress.legs[i].fsmState == PaymentLegState.held) {
        areHoldsReleased = await _releaseHold(progress, i) && areHoldsReleased;
      }
    }
    if (!areHoldsReleased) return SplitPaymentClosure.unconfirmed;
    for (final leg in progress.legs) {
      if (leg.fsmState == PaymentLegState.paid) await _saveReview(leg);
    }
    await _walRepository.cancelLockedOrder(_nextVersion(progress.order, OrderStatus.cancelled));
    return SplitPaymentClosure.cancelled;
  }

  Future<bool> _releaseHold(CheckoutSagaProgress progress, int index) async {
    final leg = progress.legs[index];
    final result = await _paymentGateway.releaseHold(
      gatewayIntentId: leg.gatewayIntentId ?? leg.idempotencyKey,
      idempotencyKey: '${leg.idempotencyKey}-release',
    );
    if (result.state == PaymentLegState.reversed) {
      await _saveTransition(progress, index, PaymentLegState.reversed, result);
      return true;
    }
    if (!_isRefused(result.state)) return false;
    await _saveReview(leg);
    await _saveTransition(progress, index, PaymentLegState.compensating);
    await _saveTransition(progress, index, PaymentLegState.failed);
    return true;
  }

  static bool _isRefused(PaymentLegState state) =>
      state == PaymentLegState.failed ||
      state == PaymentLegState.expired ||
      state == PaymentLegState.reversed;

  Future<void> _saveTransition(
    CheckoutSagaProgress progress,
    int index,
    PaymentLegState next, [
    GatewayPaymentResult? result,
  ]) async {
    final leg = progress.legs[index];
    final serverSeq = result?.serverEventSeq ?? 0;
    progress.legs[index] = PaymentLegFsm.applyTransition(
      leg: leg,
      next: next,
      incomingSeq: serverSeq > leg.serverEventSeq ? serverSeq : leg.serverEventSeq + 1,
      updatedAtServerMs: _dualClock.serverSyncedMs,
    ).copyWith(approvalCode: result?.approvalCode ?? leg.approvalCode);
    await progress.saveLeg(index, createdAtServerMs: _dualClock.serverSyncedMs);
  }

  Future<void> _saveReview(PaymentLeg leg) => _walRepository.saveExceptionEvent(
    ExceptionEvent(
      id: 'split-review-${leg.id}',
      type: ExceptionType.chargedAfterCancel,
      orderId: leg.orderId,
      paymentLegId: leg.id,
      gatewayRef: leg.edcReference ?? leg.approvalCode ?? leg.idempotencyKey,
      amountMinor: leg.amountMinor,
      status: ExceptionStatus.open,
      createdAtServerMs: _dualClock.serverSyncedMs,
    ),
  );

  Order _nextVersion(Order order, OrderStatus status) => order.copyWith(
    status: status,
    version: order.version + 1,
    updatedAtServerMs: _dualClock.serverSyncedMs,
  );
}
