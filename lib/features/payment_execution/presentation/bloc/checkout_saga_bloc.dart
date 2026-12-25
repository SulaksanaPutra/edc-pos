import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/fsm/payment_leg_fsm.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_journal_engine.dart';
import 'package:aegistill_mpos/features/payment_execution/application/checkout_saga_ledger_writer.dart';
import 'package:aegistill_mpos/features/payment_execution/application/checkout_saga_leg_executor.dart';
import 'package:aegistill_mpos/features/payment_execution/application/checkout_saga_status.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/checkout_saga_event.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/checkout_saga_state.dart';
import 'package:aegistill_mpos/ports/edc_driver_port.dart';
import 'package:aegistill_mpos/ports/payment_gateway_port.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Orchestrates single-tender and multi-leg split-tender payment sagas over
/// locked SQLCipher WAL orders (`#45`).
class CheckoutSagaBloc extends Bloc<CheckoutSagaEvent, CheckoutSagaState> {
  CheckoutSagaBloc({
    required WalRepositoryPort walRepository,
    required PaymentGatewayPort paymentGateway,
    required EdcDriverPort edcDriver,
    required DualClock dualClock,
    CheckoutSagaLedgerWriter? ledgerWriter,
    CheckoutSagaLegExecutor? legExecutor,
  }) : _walRepository = walRepository,
       _dualClock = dualClock,
       _ledgerWriter = ledgerWriter ?? CheckoutSagaLedgerWriter(walRepository: walRepository),
       _legExecutor =
           legExecutor ??
           CheckoutSagaLegExecutor(
             paymentGateway: paymentGateway,
             edcDriver: edcDriver,
             dualClock: dualClock,
           ),
       super(const CheckoutSagaState()) {
    on<CheckoutSagaLoaded>(_onLoaded);
    on<CheckoutSagaStarted>(_onStarted);
    on<CheckoutSagaExternalEventReceived>(_onExternalEventReceived);
  }

  static const int holdLeaseTtlMs = CheckoutSagaLegExecutor.holdLeaseTtlMs;

  final WalRepositoryPort _walRepository;
  final DualClock _dualClock;
  final CheckoutSagaLedgerWriter _ledgerWriter;
  final CheckoutSagaLegExecutor _legExecutor;

  Future<void> _onLoaded(CheckoutSagaLoaded event, Emitter<CheckoutSagaState> emit) async {
    emit(state.copyWith(status: CheckoutSagaStatus.loading, clearErrorMessage: true));
    final order = await _walRepository.getOrderById(event.orderId);
    if (isClosed) return;
    if (order == null || order.status != OrderStatus.locked) {
      emit(
        state.copyWith(
          status: CheckoutSagaStatus.failed,
          errorMessage: 'Order must be locked in WAL before starting payment saga.',
        ),
      );
      return;
    }
    final legs = List<PaymentLeg>.of(await _walRepository.getLegsForOrder(event.orderId))
      ..sort((a, b) => a.legIndex.compareTo(b.legIndex));
    if (isClosed) return;
    if (legs.isEmpty) {
      emit(
        state.copyWith(
          status: CheckoutSagaStatus.failed,
          errorMessage: 'No staged payment legs found for order.',
        ),
      );
      return;
    }
    final existingEntries = await _walRepository.getLedgerEntriesForOrder(event.orderId);
    if (isClosed) return;
    final lastHash = existingEntries.isEmpty
        ? LedgerJournalEngine.genesisHash
        : existingEntries.last.entryHash;
    emit(
      state.copyWith(
        status: CheckoutSagaStatus.ready,
        order: order,
        legs: List<PaymentLeg>.unmodifiable(legs),
        activeLegIndex: 0,
        ledgerEntries: List<LedgerEntry>.unmodifiable(existingEntries),
        lastLedgerHash: lastHash,
        clearErrorMessage: true,
      ),
    );
  }

  Future<void> _onStarted(CheckoutSagaStarted event, Emitter<CheckoutSagaState> emit) async {
    final order = state.order;
    if (order == null || state.legs.isEmpty) {
      return;
    }
    final workingLegs = List<PaymentLeg>.of(state.legs);
    final allEntries = List<LedgerEntry>.of(state.ledgerEntries);
    var hash = state.lastLedgerHash;
    final legTaxes = LedgerJournalEngine.allocateProRataTax(
      totalTaxMinor: order.taxMinor,
      legAmountsMinor: workingLegs.map((l) => l.amountMinor).toList(growable: false),
    );
    final isSplit = workingLegs.length > 1;
    var mdrApplied = false;
    var roundingApplied = false;

    for (var i = 0; i < workingLegs.length; i++) {
      final isFinalLeg = i == workingLegs.length - 1;
      var leg = workingLegs[i];
      if (leg.fsmState == PaymentLegState.paid) {
        continue;
      }
      leg = PaymentLegFsm.applyTransition(
        leg: leg,
        next: PaymentLegState.inFlight,
        incomingSeq: leg.serverEventSeq + 1,
        updatedAtServerMs: _dualClock.serverSyncedMs,
      );
      await _walRepository.updatePaymentLeg(leg);
      if (isClosed) return;
      workingLegs[i] = leg;
      emit(
        state.copyWith(
          status: isSplit && !isFinalLeg
              ? CheckoutSagaStatus.holdingLeg
              : CheckoutSagaStatus.executingLeg,
          legs: List<PaymentLeg>.unmodifiable(workingLegs),
          activeLegIndex: i,
        ),
      );

      if (isSplit && !isFinalLeg && leg.tenderType != TenderType.cash) {
        leg = await _legExecutor.reserveHold(order: order, leg: leg);
        await _walRepository.updatePaymentLeg(leg);
        if (isClosed) return;
        workingLegs[i] = leg;
        if (leg.fsmState != PaymentLegState.held) {
          emit(
            state.copyWith(
              status: CheckoutSagaStatus.failed,
              legs: List<PaymentLeg>.unmodifiable(workingLegs),
              errorMessage: 'Split-tender hold failed for leg ${i + 1}.',
            ),
          );
          return;
        }
        final batch = await _ledgerWriter.recordHoldReserve(
          order: order,
          leg: leg,
          previousHash: hash,
          createdAtServerMs: _dualClock.serverSyncedMs,
        );
        if (isClosed) return;
        allEntries.addAll(batch.entries);
        hash = batch.lastHash;
        emit(
          state.copyWith(
            legs: List<PaymentLeg>.unmodifiable(workingLegs),
            ledgerEntries: List<LedgerEntry>.unmodifiable(allEntries),
            lastLedgerHash: hash,
          ),
        );
        continue;
      }

      leg = await _legExecutor.captureLeg(order: order, leg: leg);
      await _walRepository.updatePaymentLeg(leg);
      workingLegs[i] = leg;
      if (isClosed) return;
      if (leg.fsmState != PaymentLegState.paid) {
        emit(
          state.copyWith(
            status: CheckoutSagaStatus.failed,
            legs: List<PaymentLeg>.unmodifiable(workingLegs),
            errorMessage: 'Payment leg ${i + 1} did not reach PAID.',
          ),
        );
        return;
      }
      final legMdr = (!mdrApplied && leg.tenderType != TenderType.cash) ? order.mdrMinor : 0;
      if (legMdr > 0) {
        mdrApplied = true;
      }
      final legRounding = (!roundingApplied && leg.tenderType == TenderType.cash)
          ? order.cashRoundingMinor
          : 0;
      if (legRounding != 0) {
        roundingApplied = true;
      }
      final batch = await _ledgerWriter.recordCapture(
        order: order,
        leg: leg,
        taxMinor: legTaxes[i],
        mdrMinor: legMdr,
        cashRoundingMinor: legRounding,
        previousHash: hash,
        createdAtServerMs: _dualClock.serverSyncedMs,
      );
      allEntries.addAll(batch.entries);
      hash = batch.lastHash;
    }

    if (isClosed) return;
    emit(state.copyWith(status: CheckoutSagaStatus.committingHolds));
    for (var i = 0; i < workingLegs.length; i++) {
      var leg = workingLegs[i];
      if (leg.fsmState != PaymentLegState.held) {
        continue;
      }
      leg = await _legExecutor.commitHold(leg: leg);
      await _walRepository.updatePaymentLeg(leg);
      if (isClosed) return;
      workingLegs[i] = leg;
      if (leg.fsmState != PaymentLegState.paid) {
        emit(
          state.copyWith(
            status: CheckoutSagaStatus.failed,
            legs: List<PaymentLeg>.unmodifiable(workingLegs),
            errorMessage: 'Failed to commit held leg ${i + 1}.',
          ),
        );
        return;
      }
      final legMdr = !mdrApplied ? order.mdrMinor : 0;
      if (legMdr > 0) {
        mdrApplied = true;
      }
      final commitBatch = await _ledgerWriter.recordHoldCommit(
        order: order,
        leg: leg,
        taxMinor: legTaxes[i],
        mdrMinor: legMdr,
        previousHash: hash,
        createdAtServerMs: _dualClock.serverSyncedMs,
      );
      allEntries.addAll(commitBatch.entries);
      hash = commitBatch.lastHash;
    }

    final paidSum = workingLegs
        .where((l) => l.fsmState == PaymentLegState.paid)
        .fold<int>(0, (sum, l) => sum + l.amountMinor);
    if (isClosed) return;
    if (!workingLegs.every((l) => l.fsmState == PaymentLegState.paid) ||
        paidSum != order.totalMinor) {
      emit(
        state.copyWith(
          status: CheckoutSagaStatus.failed,
          legs: List<PaymentLeg>.unmodifiable(workingLegs),
          ledgerEntries: List<LedgerEntry>.unmodifiable(allEntries),
          lastLedgerHash: hash,
          errorMessage: 'Paid leg sum ($paidSum) does not match order total (${order.totalMinor}).',
        ),
      );
      return;
    }

    final paidOrder = order.copyWith(
      status: OrderStatus.paid,
      version: order.version + 1,
      updatedAtServerMs: _dualClock.serverSyncedMs,
    );
    await _walRepository.commitOrderAndLegs(
      order: paidOrder,
      lineItems: const <OrderLineItem>[],
      legs: workingLegs,
    );
    if (isClosed) return;
    emit(
      state.copyWith(
        status: CheckoutSagaStatus.completed,
        order: paidOrder,
        legs: List<PaymentLeg>.unmodifiable(workingLegs),
        ledgerEntries: List<LedgerEntry>.unmodifiable(allEntries),
        lastLedgerHash: hash,
        clearErrorMessage: true,
      ),
    );
  }

  Future<void> _onExternalEventReceived(
    CheckoutSagaExternalEventReceived event,
    Emitter<CheckoutSagaState> emit,
  ) async {
    final idx = state.legs.indexWhere((l) => l.id == event.paymentLegId);
    if (idx < 0) {
      emit(state.copyWith(rejectedEventCount: state.rejectedEventCount + 1));
      return;
    }
    final currentLeg = state.legs[idx];
    final allowed = PaymentLegFsm.canTransition(
      current: currentLeg.fsmState,
      next: event.incomingState,
      currentSeq: currentLeg.serverEventSeq,
      incomingSeq: event.serverEventSeq,
    );
    if (!allowed) {
      emit(state.copyWith(rejectedEventCount: state.rejectedEventCount + 1));
      return;
    }
    final updatedLeg = PaymentLegFsm.applyTransition(
      leg: currentLeg,
      next: event.incomingState,
      incomingSeq: event.serverEventSeq,
      updatedAtServerMs: _dualClock.serverSyncedMs,
    ).copyWith(approvalCode: event.approvalCode ?? currentLeg.approvalCode);
    await _walRepository.updatePaymentLeg(updatedLeg);
    if (isClosed) return;
    final updatedLegs = List<PaymentLeg>.of(state.legs)..[idx] = updatedLeg;
    emit(state.copyWith(legs: List<PaymentLeg>.unmodifiable(updatedLegs)));
  }
}
