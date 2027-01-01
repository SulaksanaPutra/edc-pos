import 'package:equatable/equatable.dart';
import 'package:pos/features/supervisor_console/application/exception_desk_item.dart';
import 'package:pos/features/supervisor_console/application/supervisor_tab.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';

final class SupervisorConsoleState extends Equatable {
  const SupervisorConsoleState({
    this.activeTab = SupervisorTab.exceptions,
    this.historyQuery = '',
    this.historyStatus,
    this.settledMatches = const <TransactionHistoryEntry>[],
    this.exceptions = const <ExceptionDeskItem>[],
  });

  final SupervisorTab activeTab;
  final String historyQuery;
  final TransactionStatus? historyStatus;
  final List<TransactionHistoryEntry> settledMatches;
  final List<ExceptionDeskItem> exceptions;

  SupervisorConsoleState copyWith({
    SupervisorTab? activeTab,
    String? historyQuery,
    TransactionStatus? historyStatus,
    bool clearHistoryStatus = false,
    List<TransactionHistoryEntry>? settledMatches,
    List<ExceptionDeskItem>? exceptions,
  }) {
    return SupervisorConsoleState(
      activeTab: activeTab ?? this.activeTab,
      historyQuery: historyQuery ?? this.historyQuery,
      historyStatus: clearHistoryStatus ? null : (historyStatus ?? this.historyStatus),
      settledMatches: settledMatches ?? this.settledMatches,
      exceptions: exceptions ?? this.exceptions,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    activeTab,
    historyQuery,
    historyStatus,
    settledMatches,
    exceptions,
  ];
}
