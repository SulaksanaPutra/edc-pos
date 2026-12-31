import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_ledger_writer.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_leg_executor.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_status.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_state.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

class CheckoutSagaBloc extends Bloc<CheckoutSagaEvent, CheckoutSagaState> {
  CheckoutSagaBloc({
    required WalRepositoryPort walRepository,
    required PaymentGatewayPort paymentGateway,
    required EdcDriverPort edcDriver,
    required DualClock dualClock,
    required Money cashRoundingStep,
    CheckoutSagaLedgerWriter? ledgerWriter,
    CheckoutSagaLegExecutor? legExecutor,
  }) : _walRepository = walRepository,
       _dualClock = dualClock,
       _ledgerWriter =
           ledgerWriter ??
           CheckoutSagaLedgerWriter(
             walRepository: walRepository,
             cashRoundingStep: cashRoundingStep,
           ),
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

  void _emitFailed(
    Emitter<CheckoutSagaState> emit,
    Notice message, {
    List<PaymentLeg>? legs,
    List<LedgerEntry>? entries,
    String? lastLedgerHash,
  }) {
    emit(
      state.copyWith(
        status: CheckoutSagaStatus.failed,
        legs: legs == null ? null : List<PaymentLeg>.unmodifiable(legs),
        ledgerEntries: entries == null ? null : List<LedgerEntry>.unmodifiable(entries),
        lastLedgerHash: lastLedgerHash,
        errorMessage: message,
      ),
    );
  }

  Future<void> _onLoaded(CheckoutSagaLoaded event, Emitter<CheckoutSagaState> emit) async {
    emit(state.copyWith(status: CheckoutSagaStatus.loading, clearErrorMessage: true));
    final order = await _walRepository.getOrderById(event.orderId);
    if (isClosed) return;
    if (order == null || order.status != OrderStatus.locked) {
      _emitFailed(emit, const Notice(NoticeCode.splitNotReady));
      return;
    }
    final legs = List<PaymentLeg>.of(await _walRepository.getLegsForOrder(event.orderId))
      ..sort((a, b) => a.legIndex.compareTo(b.legIndex));
    if (isClosed) return;
    if (legs.isEmpty) {
      _emitFailed(emit, const Notice(NoticeCode.splitNotReady));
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
    if (order == null || state.legs.isEmpty) return;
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
      if (leg.fsmState == PaymentLegState.paid) continue;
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
          _emitFailed(emit, Notice(NoticeCode.splitPaymentFailed, count: i + 1), legs: workingLegs);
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
        _emitFailed(emit, Notice(NoticeCode.splitPaymentFailed, count: i + 1), legs: workingLegs);
        return;
      }
      final legMdr = (!mdrApplied && leg.tenderType != TenderType.cash) ? order.mdrMinor.minor : 0;
      if (legMdr > 0) mdrApplied = true;
      final legRounding = (!roundingApplied && leg.tenderType == TenderType.cash)
          ? order.cashRoundingMinor.minor
          : 0;
      if (legRounding != 0) roundingApplied = true;
      final batch = await _ledgerWriter.recordCapture(
        order: order,
        leg: leg,
        taxMinor: legTaxes[i].minor,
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
      if (leg.fsmState != PaymentLegState.held) continue;
      leg = await _legExecutor.commitHold(leg: leg);
      await _walRepository.updatePaymentLeg(leg);
      if (isClosed) return;
      workingLegs[i] = leg;
      if (leg.fsmState != PaymentLegState.paid) {
        _emitFailed(emit, Notice(NoticeCode.splitPaymentFailed, count: i + 1), legs: workingLegs);
        return;
      }
      final legMdr = !mdrApplied ? order.mdrMinor.minor : 0;
      if (legMdr > 0) mdrApplied = true;
      final commitBatch = await _ledgerWriter.recordHoldCommit(
        order: order,
        leg: leg,
        taxMinor: legTaxes[i].minor,
        mdrMinor: legMdr,
        previousHash: hash,
        createdAtServerMs: _dualClock.serverSyncedMs,
      );
      allEntries.addAll(commitBatch.entries);
      hash = commitBatch.lastHash;
    }

    final paidSum = workingLegs
        .where((l) => l.fsmState == PaymentLegState.paid)
        .fold<int>(0, (sum, l) => sum + l.amountMinor.minor);
    if (isClosed) return;
    if (!workingLegs.every((l) => l.fsmState == PaymentLegState.paid) ||
        paidSum != order.totalMinor.minor) {
      _emitFailed(
        emit,
        const Notice(NoticeCode.splitTotalMismatch),
        legs: workingLegs,
        entries: allEntries,
        lastLedgerHash: hash,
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
