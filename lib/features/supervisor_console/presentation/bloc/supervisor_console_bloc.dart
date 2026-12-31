import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/features/supervisor_console/application/exception_desk_item.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_event.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_state.dart';
import 'package:pos/ports/wal_repository_port.dart';

export 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_event.dart';
export 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_state.dart';

class SupervisorConsoleBloc extends Bloc<SupervisorConsoleEvent, SupervisorConsoleState> {
  SupervisorConsoleBloc({required WalRepositoryPort walRepository})
    : _walRepository = walRepository,
      super(const SupervisorConsoleState()) {
    on<SupervisorConsoleExceptionsLoadRequested>(_onExceptionsLoadRequested);
    on<SupervisorConsoleTabSelected>(_onTabSelected);
    on<SupervisorConsoleHistoryQueryChanged>(_onHistoryQueryChanged);
    on<SupervisorConsoleHistoryStatusSelected>(_onHistoryStatusSelected);
  }

  final WalRepositoryPort _walRepository;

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
            exceptionType: ev.type.name,
            orderId: ev.orderId ?? '-',
            summary: ev.reasonCode?.name ?? ev.gatewayRef,
            amountMinor: ev.amountMinor.minor,
            targetOrderAlreadyPaid: false,
          ),
        )
        .toList(growable: false);
    emit(state.copyWith(exceptions: items));
  }

  void _onTabSelected(SupervisorConsoleTabSelected event, Emitter<SupervisorConsoleState> emit) {
    emit(state.copyWith(activeTab: event.tab));
  }

  void _onHistoryQueryChanged(
    SupervisorConsoleHistoryQueryChanged event,
    Emitter<SupervisorConsoleState> emit,
  ) {
    emit(state.copyWith(historyQuery: event.query));
  }

  void _onHistoryStatusSelected(
    SupervisorConsoleHistoryStatusSelected event,
    Emitter<SupervisorConsoleState> emit,
  ) {
    emit(state.copyWith(historyStatus: event.status, clearHistoryStatus: event.status == null));
  }
}
