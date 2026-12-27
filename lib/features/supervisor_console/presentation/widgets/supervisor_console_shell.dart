import 'package:aegistill_mpos/core/ui/layout/aegis_top_status_bar.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_segmented_control.dart';
import 'package:aegistill_mpos/features/supervisor_console/application/supervisor_tab.dart';
import 'package:flutter/material.dart';

/// Supervisor Console 3-tab route shell with live exception counter (`#71`).
class SupervisorConsoleShell extends StatelessWidget {
  const SupervisorConsoleShell({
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

  String _tabLabel(SupervisorTab tab) {
    return switch (tab) {
      SupervisorTab.exceptions => 'Exceptions ($openExceptionCount)',
      SupervisorTab.historyReversals => 'History & Reversals',
      SupervisorTab.endOfDay => 'End of Day',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AegisTopStatusBar.supervisorConsole(
          title: 'Supervisor Console',
          batchNumber: batchNumber,
          isBatchOpen: !batchSettled,
          tabs: <AegisSegmentOption<String>>[
            for (final tab in SupervisorTab.values)
              AegisSegmentOption<String>(
                value: tab.name,
                itemKey: ValueKey<String>('supervisor-tab-${tab.name}'),
                label: _tabLabel(tab),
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
