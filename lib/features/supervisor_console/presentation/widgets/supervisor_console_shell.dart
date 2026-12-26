import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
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
    final batchLabel = batchSettled
        ? 'Batch #$batchNumber · Settled'
        : 'Batch #$batchNumber · Open';
    final badgeLabel = openExceptionCount == 1 ? '1 Exception' : '$openExceptionCount Exceptions';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AegisSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AegisSurfaceCard(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AegisSpacing.sm,
              runSpacing: AegisSpacing.sm,
              children: <Widget>[
                OutlinedButton.icon(
                  key: const ValueKey<String>('supervisor-back-register-btn'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(120, 48),
                    shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
                    foregroundColor: AegisColors.onSurface,
                  ),
                  onPressed: onBackToRegister,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Register'),
                ),
                Text(
                  'Supervisor Console',
                  style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                ),
                DecoratedBox(
                  key: const ValueKey<String>('supervisor-batch-pill'),
                  decoration: BoxDecoration(
                    color: batchSettled
                        ? AegisColors.successContainer
                        : AegisColors.warningContainer,
                    borderRadius: AegisRadii.pillRadius,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AegisSpacing.sm,
                      vertical: AegisSpacing.xs,
                    ),
                    child: Text(
                      '$batchLabel · $badgeLabel',
                      style: AegisTypography.labelMd.copyWith(
                        color: batchSettled
                            ? AegisColors.onSuccessContainer
                            : AegisColors.onWarningContainer,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AegisSpacing.md),
          AegisInsetContainer(
            hasBorder: true,
            child: Wrap(
              spacing: AegisSpacing.xs,
              runSpacing: AegisSpacing.xs,
              children: <Widget>[
                for (final tab in SupervisorTab.values)
                  OutlinedButton(
                    key: ValueKey<String>('supervisor-tab-${tab.name}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(120, 48),
                      backgroundColor: tab == activeTab ? AegisColors.surfaceContainer : null,
                      shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
                      foregroundColor: AegisColors.onSurface,
                    ),
                    onPressed: () => onSelectTab(tab),
                    child: Text(_tabLabel(tab)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AegisSpacing.md),
          tabContent,
        ],
      ),
    );
  }
}
