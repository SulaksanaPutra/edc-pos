import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/copy/strings/supervisor_strings.dart';
import 'package:pos/core/ui/layout/pos_top_status_bar.dart';
import 'package:pos/core/ui/primitives/pos_segmented_control.dart';
import 'package:pos/features/supervisor_console/application/supervisor_tab.dart';

class SupervisorConsoleScreen extends StatelessWidget {
  const SupervisorConsoleScreen({
    required this.batchNumber,
    required this.batchSettled,
    required this.openExceptionCount,
    required this.activeTab,
    required this.onSelectTab,
    required this.onBackToRegister,
    required this.tabContent,
    super.key,
  });

  final int batchNumber;
  final bool batchSettled;
  final int openExceptionCount;
  final SupervisorTab activeTab;
  final ValueChanged<SupervisorTab> onSelectTab;
  final VoidCallback onBackToRegister;
  final Widget tabContent;

  String _tabLabel(SupervisorStrings strings, SupervisorTab tab) {
    return switch (tab) {
      SupervisorTab.exceptions => strings.exceptionsTab(openExceptionCount),
      SupervisorTab.historyReversals => strings.historyTab,
      SupervisorTab.endOfDay => strings.endOfDayTab,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PosTopStatusBar.supervisorConsole(
          title: context.strings.supervisor.console,
          batchNumber: batchNumber,
          isBatchOpen: !batchSettled,
          tabs: <SegmentOption<String>>[
            for (final tab in SupervisorTab.values)
              SegmentOption<String>(
                value: tab.name,
                itemKey: ValueKey<String>('supervisor-tab-${tab.name}'),
                label: _tabLabel(context.strings.supervisor, tab),
              ),
          ],
          selectedTabValue: activeTab.name,
          onBackToRegister: onBackToRegister,
          onTabChanged: (value) {
            final match = SupervisorTab.values.firstWhere(
              (tab) => tab.name == value,
              orElse: () => activeTab,
            );
            onSelectTab(match);
          },
        ),
        Expanded(child: tabContent),
      ],
    );
  }
}
