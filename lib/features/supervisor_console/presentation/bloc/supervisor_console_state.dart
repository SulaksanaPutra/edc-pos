import 'package:equatable/equatable.dart';
import 'package:pos/features/supervisor_console/application/exception_desk_item.dart';
import 'package:pos/features/supervisor_console/application/supervisor_tab.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';

final class SupervisorConsoleState extends Equatable {
  const SupervisorConsoleState({
    this.activeTab = SupervisorTab.exceptions,
    this.historyQuery = '',
    this.historyStatus,
    this.exceptions = const <ExceptionDeskItem>[],
  });

  final SupervisorTab activeTab;
  final String historyQuery;
  final TransactionStatus? historyStatus;
  final List<ExceptionDeskItem> exceptions;

  SupervisorConsoleState copyWith({
    SupervisorTab? activeTab,
    String? historyQuery,
    TransactionStatus? historyStatus,
    bool clearHistoryStatus = false,
    List<ExceptionDeskItem>? exceptions,
  }) {
    return SupervisorConsoleState(
      activeTab: activeTab ?? this.activeTab,
      historyQuery: historyQuery ?? this.historyQuery,
      historyStatus: clearHistoryStatus ? null : (historyStatus ?? this.historyStatus),
      exceptions: exceptions ?? this.exceptions,
    );
  }

  @override
  List<Object?> get props => <Object?>[activeTab, historyQuery, historyStatus, exceptions];
}
