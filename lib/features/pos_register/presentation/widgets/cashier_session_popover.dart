import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_anchored_popover.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_count_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/features/pos_register/application/staging_chaos_tap_detector.dart';
import 'package:flutter/material.dart';

/// Canonical Screen 02I Cashier Session & Navigation Popover (`#54`).
class CashierSessionPopover extends StatelessWidget {
  const CashierSessionPopover({
    required this.anchorRect,
    required this.operatorName,
    required this.operatorRole,
    required this.shiftLabel,
    required this.shiftStartedTimeLabel,
    required this.openingFloatMinor,
    required this.onLockTerminal,
    required this.onOpenDiagnostics,
    required this.onOpenSupervisorConsole,
    super.key,
    this.uptimeLabel,
    this.exceptionCount = 0,
    this.isGuestSelfCheckout = false,
    this.enableChaosEntry = kAegisEnableChaos,
    this.onExitGuestSelfCheckout,
    this.onHardRepopulateSqlite,
    this.onOpenChaosConsole,
    this.onClose,
  });

  final Rect anchorRect;
  final String operatorName;
  final String operatorRole;
  final String shiftLabel;
  final String shiftStartedTimeLabel;
  final String? uptimeLabel;
  final int openingFloatMinor;
  final int exceptionCount;
  final bool isGuestSelfCheckout;
  final VoidCallback onLockTerminal;
  final VoidCallback onOpenDiagnostics;
  final VoidCallback onOpenSupervisorConsole;
  final bool enableChaosEntry;
  final VoidCallback? onExitGuestSelfCheckout;
  final VoidCallback? onHardRepopulateSqlite;
  final VoidCallback? onOpenChaosConsole;
  final VoidCallback? onClose;

  String get _initials {
    final parts = operatorName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) {
      return 'OP';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final chaosCallback = onOpenChaosConsole;
    final exitGuestCallback = onExitGuestSelfCheckout;
    final hardRepopulateCallback = onHardRepopulateSqlite;

    return AegisAnchoredPopover(
      anchorRect: anchorRect,
      width: AegisAnchoredPopover.minPopoverWidth,
      title: 'Cashier Session',
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AegisInsetContainer(
            hasBorder: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      key: const ValueKey<String>('cashier-initials-badge'),
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AegisColors.primary,
                        borderRadius: AegisRadii.pillRadius,
                      ),
                      child: Text(
                        _initials,
                        style: AegisTypography.titleMd.copyWith(color: AegisColors.onPrimary),
                      ),
                    ),
                    const SizedBox(width: AegisSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            operatorName,
                            style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            uptimeLabel != null
                                ? '$operatorRole · Uptime $uptimeLabel'
                                : '$operatorRole · Shift $shiftLabel (since $shiftStartedTimeLabel)',
                            style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AegisSpacing.sm),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Opening Float',
                        style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AegisSpacing.xs),
                    AegisCurrencyText(
                      key: const ValueKey<String>('cashier-opening-float'),
                      amountMinor: openingFloatMinor,
                      style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AegisSpacing.sm),
          if (isGuestSelfCheckout && exitGuestCallback != null)
            _SessionActionTile(
              key: const ValueKey<String>('session-action-exit-guest'),
              icon: Icons.logout_rounded,
              label: 'Exit Self-Checkout (Staff Login)',
              onTap: exitGuestCallback,
            )
          else
            _SessionActionTile(
              key: const ValueKey<String>('session-action-lock'),
              icon: Icons.lock_outline_rounded,
              label: 'Lock Terminal / Switch Cashier',
              onTap: onLockTerminal,
            ),
          _SessionActionTile(
            key: const ValueKey<String>('session-action-diagnostics'),
            icon: Icons.monitor_heart_outlined,
            label: 'System & Peripheral Diagnostics',
            onTap: onOpenDiagnostics,
          ),
          if (!isGuestSelfCheckout && hardRepopulateCallback != null)
            _SessionActionTile(
              key: const ValueKey<String>('session-action-hard-repopulate'),
              icon: Icons.storage_rounded,
              label: 'Hard Repopulate SQLite',
              onTap: hardRepopulateCallback,
            ),
          _SessionActionTile(
            key: const ValueKey<String>('session-action-supervisor'),
            icon: Icons.admin_panel_settings_outlined,
            label: 'Supervisor Console & EOD',
            badgeCount: exceptionCount,
            onTap: onOpenSupervisorConsole,
          ),
          if (enableChaosEntry && chaosCallback != null)
            _SessionActionTile(
              key: const ValueKey<String>('session-action-chaos'),
              icon: Icons.science_outlined,
              label: 'Chaos Fault Console (Staging)',
              onTap: chaosCallback,
            ),
        ],
      ),
    );
  }
}

class _SessionActionTile extends StatelessWidget {
  const _SessionActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AegisRadii.controlRadius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AegisSpacing.sm,
            vertical: AegisSpacing.xs,
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 20, color: AegisColors.onSurface),
              const SizedBox(width: AegisSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                ),
              ),
              if (badgeCount > 0)
                AegisCountBadge(
                  key: const ValueKey<String>('supervisor-exception-badge'),
                  label: '$badgeCount open',
                  tone: AegisCountBadgeTone.criticalSolid,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
