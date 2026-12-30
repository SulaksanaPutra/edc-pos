import 'package:equatable/equatable.dart';
import 'package:pos/features/supervisor_console/application/exception_desk_item.dart';
import 'package:pos/features/supervisor_console/application/supervisor_tab.dart';

final class SupervisorConsoleState extends Equatable {
  const SupervisorConsoleState({
    this.activeTab = SupervisorTab.exceptions,
    this.historyQuery = '',
    this.historyStatus = 'All',
    this.exceptions = const <ExceptionDeskItem>[],
  });

  final SupervisorTab activeTab;
  final String historyQuery;
  final String historyStatus;
  final List<ExceptionDeskItem> exceptions;

  SupervisorConsoleState copyWith({
    SupervisorTab? activeTab,
    String? historyQuery,
    String? historyStatus,
    List<ExceptionDeskItem>? exceptions,
  }) {
    return SupervisorConsoleState(
      activeTab: activeTab ?? this.activeTab,
      historyQuery: historyQuery ?? this.historyQuery,
      historyStatus: historyStatus ?? this.historyStatus,
      exceptions: exceptions ?? this.exceptions,
    );
  }

  @override
  List<Object?> get props => <Object?>[activeTab, historyQuery, historyStatus, exceptions];
}
