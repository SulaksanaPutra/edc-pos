import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_closing.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_totals_loader.dart';
import 'package:pos/features/supervisor_console/application/eod_closure_gate_engine.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/end_of_day_event.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/end_of_day_state.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/order_reversal_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

export 'package:pos/features/supervisor_console/presentation/bloc/end_of_day_event.dart';
export 'package:pos/features/supervisor_console/presentation/bloc/end_of_day_state.dart';

class EndOfDayBloc extends Bloc<EndOfDayEvent, EndOfDayState> {
  EndOfDayBloc({
    required WalRepositoryPort walRepository,
    required OrderReversalPort reversals,
    required EdcDriverPort edcDriver,
    required PaymentGatewayPort paymentGateway,
    required DualClock clock,
    required ShiftSession shift,
  }) : _walRepository = walRepository,
       _reversals = reversals,
       _edcDriver = edcDriver,
       _paymentGateway = paymentGateway,
       _clock = clock,
       _shift = shift,
       super(const EndOfDayState()) {
    on<EndOfDayLoadRequested>(_onLoadRequested);
    on<EndOfDayCashCounted>(_onCashCounted);
    on<EndOfDayCloseRequested>(_onCloseRequested);
  }

  final WalRepositoryPort _walRepository;
  final OrderReversalPort _reversals;
  final EdcDriverPort _edcDriver;
  final PaymentGatewayPort _paymentGateway;
  final DualClock _clock;
  final ShiftSession _shift;

  Future<void> _onLoadRequested(EndOfDayLoadRequested event, Emitter<EndOfDayState> emit) async {
    emit(state.copyWith(status: EndOfDayStatus.loading));
    try {
      final totals = await EndOfDayTotalsLoader(
        walRepository: _walRepository,
        reversals: _reversals,
        edcDriver: _edcDriver,
        paymentGateway: _paymentGateway,
        onSourceError: addError,
      ).load(_shift);
      if (isClosed) {
        return;
      }
      emit(state.copyWith(status: EndOfDayStatus.ready, totals: totals));
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) {
        return;
      }
      emit(state.copyWith(status: EndOfDayStatus.loadFailed));
    }
  }

  void _onCashCounted(EndOfDayCashCounted event, Emitter<EndOfDayState> emit) {
    if (event.amountMinor < 0) {
      return;
    }
    emit(state.copyWith(countedCash: Money(event.amountMinor, _shift.openingFloatMinor.currency)));
  }

  Future<void> _onCloseRequested(EndOfDayCloseRequested event, Emitter<EndOfDayState> emit) async {
    final totals = state.totals;
    final countedCash = state.countedCash;
    if (!state.canClose || totals == null || countedCash == null) {
      return;
    }
    final closing = EndOfDayClosing(totals: totals, countedCash: countedCash);
    final decision = const EodClosureGateEngine().settleShift(
      openExceptionCount: event.openExceptionCount,
      unfinishedPaymentCount: totals.unfinishedPaymentCount,
      heldOrderCount: totals.heldOrderCount,
      netRailVarianceMinor: closing.netRailVarianceMinor,
      cashVarianceMinor: closing.cashVariance.minor,
      supervisorPinVerified: !closing.needsApproval || event.supervisorId != null,
      reasonCode: event.reasonCode?.wireValue,
      paidLegIds: totals.paidLegs.map((leg) => leg.id).toList(growable: false),
      countedClosingCashMinor: countedCash.minor,
      cashDropMinor: 0,
    );
    if (!decision.allowed) {
      return;
    }
    emit(state.copyWith(status: EndOfDayStatus.closing));
    final closedAtServerMs = _clock.serverSyncedMs;
    try {
      await _walRepository.settleShift(
        shift: _shift.copyWith(
          status: ShiftStatus.closed,
          batchStatus: BatchStatus.settled,
          closedAtServerMs: closedAtServerMs,
        ),
        reconciliation: closing.toReconciliation(
          shift: _shift,
          closedAtServerMs: closedAtServerMs,
          reasonCode: event.reasonCode,
          supervisorId: event.supervisorId,
        ),
      );
      if (isClosed) {
        return;
      }
      emit(state.copyWith(status: EndOfDayStatus.closed));
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) {
        return;
      }
      emit(state.copyWith(status: EndOfDayStatus.closeFailed));
    }
  }
}
