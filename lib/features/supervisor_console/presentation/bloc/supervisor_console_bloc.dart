import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/features/supervisor_console/application/exception_desk_item.dart';
import 'package:pos/features/supervisor_console/application/shift_sales_loader.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_event.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_state.dart';
import 'package:pos/ports/order_reversal_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

export 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_event.dart';
export 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_state.dart';

class SupervisorConsoleBloc extends Bloc<SupervisorConsoleEvent, SupervisorConsoleState> {
  SupervisorConsoleBloc({
    required WalRepositoryPort walRepository,
    required OrderReversalPort reversals,
  }) : _walRepository = walRepository,
       _reversals = reversals,
       super(const SupervisorConsoleState()) {
    on<SupervisorConsoleExceptionsLoadRequested>(_onExceptionsLoadRequested);
    on<SupervisorConsoleExceptionResolved>(_onExceptionResolved);
    on<SupervisorConsoleTabSelected>(_onTabSelected);
    on<SupervisorConsoleHistoryQueryChanged>(_onHistoryQueryChanged);
    on<SupervisorConsoleHistoryStatusSelected>(_onHistoryStatusSelected);
  }

  final WalRepositoryPort _walRepository;
  final OrderReversalPort _reversals;

  Future<void> _onExceptionsLoadRequested(
    SupervisorConsoleExceptionsLoadRequested event,
    Emitter<SupervisorConsoleState> emit,
  ) async {
    final open = await _walRepository.getOpenExceptions();
    if (isClosed) {
      return;
    }
    final items = open
        .map(
          (ExceptionEvent ev) => ExceptionDeskItem(
            exceptionId: ev.id,
            exceptionType: ev.reasonCode == StructuredReasonCode.bootRecoveryDeferred
                ? ExceptionDeskItem.unresolvedPaymentType
                : ev.type.name,
            orderId: ev.orderId ?? '-',
            summary: ev.reasonCode == StructuredReasonCode.bootRecoveryDeferred
                ? ev.gatewayRef
                : ev.reasonCode?.name ?? ev.gatewayRef,
            amountMinor: ev.amountMinor.minor,
            targetOrderAlreadyPaid: false,
          ),
        )
        .toList(growable: false);
    emit(state.copyWith(exceptions: items));
  }

  Future<void> _onExceptionResolved(
    SupervisorConsoleExceptionResolved event,
    Emitter<SupervisorConsoleState> emit,
  ) async {
    final open = await _walRepository.getOpenExceptions();
    for (final exception in open.where((candidate) => candidate.id == event.exceptionId)) {
      await _walRepository.saveExceptionEvent(
        exception.copyWith(
          status: event.isRefunded ? ExceptionStatus.refunded : ExceptionStatus.resolved,
          resolvedBySupervisorId: event.supervisorId,
          resolvedAtServerMs: event.resolvedAtServerMs,
        ),
      );
    }
    if (isClosed) {
      return;
    }
    add(const SupervisorConsoleExceptionsLoadRequested());
  }

  void _onTabSelected(SupervisorConsoleTabSelected event, Emitter<SupervisorConsoleState> emit) {
    emit(state.copyWith(activeTab: event.tab));
  }

  Future<void> _onHistoryQueryChanged(
    SupervisorConsoleHistoryQueryChanged event,
    Emitter<SupervisorConsoleState> emit,
  ) async {
    emit(state.copyWith(historyQuery: event.query));
    final orders = await _reversals.findSettledOrders(event.query);
    final matches = await ShiftSalesLoader(_walRepository).toHistory(orders);
    if (isClosed || state.historyQuery != event.query) {
      return;
    }
    emit(state.copyWith(settledMatches: matches));
  }

  void _onHistoryStatusSelected(
    SupervisorConsoleHistoryStatusSelected event,
    Emitter<SupervisorConsoleState> emit,
  ) {
    emit(state.copyWith(historyStatus: event.status, clearHistoryStatus: event.status == null));
  }
}
