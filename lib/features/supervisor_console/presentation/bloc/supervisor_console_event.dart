import 'package:equatable/equatable.dart';
import 'package:pos/features/supervisor_console/application/supervisor_tab.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';

sealed class SupervisorConsoleEvent extends Equatable {
  const SupervisorConsoleEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class SupervisorConsoleExceptionsLoadRequested extends SupervisorConsoleEvent {
  const SupervisorConsoleExceptionsLoadRequested();
}

final class SupervisorConsoleTabSelected extends SupervisorConsoleEvent {
  const SupervisorConsoleTabSelected(this.tab);

  final SupervisorTab tab;

  @override
  List<Object?> get props => <Object?>[tab];
}

final class SupervisorConsoleHistoryQueryChanged extends SupervisorConsoleEvent {
  const SupervisorConsoleHistoryQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => <Object?>[query];
}

final class SupervisorConsoleHistoryStatusSelected extends SupervisorConsoleEvent {
  const SupervisorConsoleHistoryStatusSelected(this.status);

  final TransactionStatus? status;

  @override
  List<Object?> get props => <Object?>[status];
}

final class SupervisorConsoleExceptionResolved extends SupervisorConsoleEvent {
  const SupervisorConsoleExceptionResolved({
    required this.exceptionId,
    required this.supervisorId,
    required this.resolvedAtServerMs,
    this.isRefunded = true,
  });

  final String exceptionId;
  final String supervisorId;
  final int resolvedAtServerMs;
  final bool isRefunded;

  @override
  List<Object?> get props => <Object?>[exceptionId, supervisorId, resolvedAtServerMs, isRefunded];
}
