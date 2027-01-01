import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/order.dart';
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
import 'package:pos/features/payment_execution/application/checkout_saga_progress.dart';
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
             walRepository: walRepository,
             paymentGateway: paymentGateway,
             edcDriver: edcDriver,
             dualClock: dualClock,
           ),
       super(const CheckoutSagaState()) {
    on<CheckoutSagaLoaded>(_onLoaded);
    on<CheckoutSagaStarted>(_onStarted);
    on<CheckoutSagaExternalEventReceived>(_onExternalEventReceived);
    on<CheckoutSagaCodeCheckRequested>(_onCodeCheckRequested);
    on<CheckoutSagaPaymentCancelled>(_onPaymentCancelled);
  }

  static const int holdLeaseTtlMs = CheckoutSagaLegExecutor.holdLeaseTtlMs;

  final WalRepositoryPort _walRepository;
  final DualClock _dualClock;
  final CheckoutSagaLedgerWriter _ledgerWriter;
  final CheckoutSagaLegExecutor _legExecutor;

  void _emitProgress(
    Emitter<CheckoutSagaState> emit,
    CheckoutSagaProgress progress, {
    CheckoutSagaStatus? status,
    Order? order,
    int? activeLegIndex,
    Notice? errorMessage,
  }) {
    emit(
      state.copyWith(
        status: status,
        order: order,
        legs: List<PaymentLeg>.unmodifiable(progress.legs),
        activeLegIndex: activeLegIndex,
        ledgerEntries: List<LedgerEntry>.unmodifiable(progress.entries),
        lastLedgerHash: progress.lastHash,
        errorMessage: errorMessage,
        clearPaymentCode: true,
      ),
    );
  }

  void _emitFailed(
    Emitter<CheckoutSagaState> emit,
    Notice message,
    CheckoutSagaProgress progress,
  ) => _emitProgress(emit, progress, status: CheckoutSagaStatus.failed, errorMessage: message);

  void _emitNotReady(Emitter<CheckoutSagaState> emit) => emit(
    state.copyWith(
      status: CheckoutSagaStatus.failed,
      errorMessage: const Notice(NoticeCode.splitNotReady),
    ),
  );

  Future<void> _onLoaded(CheckoutSagaLoaded event, Emitter<CheckoutSagaState> emit) async {
    emit(state.copyWith(status: CheckoutSagaStatus.loading, clearErrorMessage: true));
    final order = await _walRepository.getOrderById(event.orderId);
    if (isClosed) return;
    if (order == null || order.status != OrderStatus.locked) {
      _emitNotReady(emit);
      return;
    }
    final legs = List<PaymentLeg>.of(await _walRepository.getLegsForOrder(event.orderId))
      ..sort((a, b) => a.legIndex.compareTo(b.legIndex));
    if (isClosed) return;
    if (legs.isEmpty) {
      _emitNotReady(emit);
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
    if (order == null || !state.canStart) return;
    final progress = CheckoutSagaProgress(
      order: order,
      legs: state.legs,
      entries: state.ledgerEntries,
      lastHash: state.lastLedgerHash,
      walRepository: _walRepository,
      ledgerWriter: _ledgerWriter,
    );
    emit(state.copyWith(status: CheckoutSagaStatus.executingLeg, clearErrorMessage: true));
    try {
      await _collectPayments(progress, emit);
      if (isClosed || state.status == CheckoutSagaStatus.failed) return;
      await _commitHolds(progress, emit);
      if (isClosed || state.status == CheckoutSagaStatus.failed) return;
      if (!progress.isFullyPaid) {
        _emitFailed(emit, const Notice(NoticeCode.splitTotalMismatch), progress);
        return;
      }
      final paidOrder = order.copyWith(
        status: OrderStatus.paid,
        version: order.version + 1,
        updatedAtServerMs: _dualClock.serverSyncedMs,
      );
      await _walRepository.markOrderPaid(paidOrder);
      if (isClosed) return;
      _emitProgress(emit, progress, status: CheckoutSagaStatus.completed, order: paidOrder);
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) return;
      _emitFailed(emit, progress.interruptionNotice, progress);
    }
  }

  Future<void> _collectPayments(
    CheckoutSagaProgress progress,
    Emitter<CheckoutSagaState> emit,
  ) async {
    final legs = progress.legs;
    for (var i = 0; i < legs.length; i++) {
      if (legs[i].fsmState.isCollected) {
        await progress.saveLeg(i, createdAtServerMs: _dualClock.serverSyncedMs);
        if (isClosed) return;
        continue;
      }
      final needsHold = i < legs.length - 1 && legs[i].tenderType == TenderType.edcCard;
      final inFlight = PaymentLegFsm.applyTransition(
        leg: legs[i],
        next: PaymentLegState.inFlight,
        incomingSeq: legs[i].serverEventSeq + 1,
        updatedAtServerMs: _dualClock.serverSyncedMs,
      );
      await _walRepository.updatePaymentLeg(inFlight);
      if (isClosed) return;
      legs[i] = inFlight;
      _emitProgress(
        emit,
        progress,
        status: i < legs.length - 1
            ? CheckoutSagaStatus.holdingLeg
            : CheckoutSagaStatus.executingLeg,
        activeLegIndex: i,
      );
      legs[i] = needsHold
          ? await _legExecutor.reserveHold(order: progress.order, leg: inFlight)
          : await _legExecutor.captureLeg(
              leg: inFlight,
              onCode: (code) {
                if (!isClosed) emit(state.copyWith(paymentCode: code));
              },
            );
      await progress.saveLeg(i, createdAtServerMs: _dualClock.serverSyncedMs);
      if (isClosed) return;
      if (legs[i].fsmState != (needsHold ? PaymentLegState.held : PaymentLegState.paid)) {
        _emitFailed(emit, progress.interruptionNotice, progress);
        return;
      }
      _emitProgress(emit, progress);
    }
  }

  void _onCodeCheckRequested(
    CheckoutSagaCodeCheckRequested event,
    Emitter<CheckoutSagaState> emit,
  ) => _legExecutor.checkCode();

  Future<void> _onPaymentCancelled(
    CheckoutSagaPaymentCancelled event,
    Emitter<CheckoutSagaState> emit,
  ) => _legExecutor.cancelPayment().onError(addError);

  @override
  Future<void> close() {
    unawaited(_legExecutor.close().onError(addError));
    return super.close();
  }

  Future<void> _commitHolds(CheckoutSagaProgress progress, Emitter<CheckoutSagaState> emit) async {
    _emitProgress(emit, progress, status: CheckoutSagaStatus.committingHolds);
    final legs = progress.legs;
    for (var i = 0; i < legs.length; i++) {
      if (legs[i].fsmState != PaymentLegState.held) continue;
      legs[i] = await _legExecutor.commitHold(leg: legs[i]);
      await progress.saveLeg(i, createdAtServerMs: _dualClock.serverSyncedMs);
      if (isClosed) return;
      if (legs[i].fsmState != PaymentLegState.paid) {
        _emitFailed(emit, progress.interruptionNotice, progress);
        return;
      }
    }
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
