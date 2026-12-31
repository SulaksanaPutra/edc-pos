import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_anchored_popover.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
import 'package:pos/features/register/application/staging_chaos_tap_detector.dart';

part 'cashier_session_action_tile.dart';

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
    this.systemStatusLabel = '',
    this.systemStatusTone = StatusTone.neutral,
    this.edcStatusLabel = 'EDC',
    this.edcStatusTone = StatusTone.neutral,
    this.printerStatusLabel = 'Printer',
    this.printerStatusTone = StatusTone.neutral,
    this.enableChaosEntry = kEnableChaos,
    this.onSystemStatusTap,
    this.onEdcStatusTap,
    this.onPrinterStatusTap,
    this.onExitGuestSelfCheckout,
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
  final String systemStatusLabel;
  final StatusTone systemStatusTone;
  final String edcStatusLabel;
  final StatusTone edcStatusTone;
  final String printerStatusLabel;
  final StatusTone printerStatusTone;
  final VoidCallback onLockTerminal;
  final VoidCallback onOpenDiagnostics;
  final VoidCallback onOpenSupervisorConsole;
  final bool enableChaosEntry;
  final VoidCallback? onSystemStatusTap;
  final VoidCallback? onEdcStatusTap;
  final VoidCallback? onPrinterStatusTap;
  final VoidCallback? onExitGuestSelfCheckout;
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

  String get _formattedRole {
    final trimmed = operatorRole.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    return trimmed
        .split(RegExp(r'[\s_]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final chaosCallback = onOpenChaosConsole;
    final exitGuestCallback = onExitGuestSelfCheckout;
    final showChaosEntry = !kReleaseMode && enableChaosEntry && chaosCallback != null;
    final roleDisplay = _formattedRole;

    return PosAnchoredPopover(
      anchorRect: anchorRect,
      title: context.strings.register.cashierSession,
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          PosInsetContainer(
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
                        color: PosColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        _initials,
                        style: PosTypography.titleMd.copyWith(color: PosColors.onPrimary),
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            operatorName,
                            style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            uptimeLabel != null
                                ? context.strings.register.uptime(roleDisplay, uptimeLabel ?? '')
                                : context.strings.register.shiftSince(
                                    roleDisplay,
                                    shiftLabel,
                                    shiftStartedTimeLabel,
                                  ),
                            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.sm),
                const Divider(height: 1, color: PosColors.outlineVariant),
                const SizedBox(height: Spacing.sm),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        context.strings.register.openingFloat,
                        style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: Spacing.xs),
                    PosCurrencyText(
                      key: const ValueKey<String>('cashier-opening-float'),
                      amountMinor: openingFloatMinor,
                      style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.sm),
          PosSmoothStepSwitcher(
            animateSize: false,
            slide: false,
            child: exitGuestCallback != null
                ? _SessionActionTile(
                    key: const ValueKey<String>('session-action-exit-guest'),
                    icon: LucideIcons.logOut,
                    label: context.strings.register.exitSelfCheckout,
                    onTap: exitGuestCallback,
                  )
                : _SessionActionTile(
                    key: const ValueKey<String>('session-action-lock'),
                    icon: LucideIcons.lock,
                    label: context.strings.register.lockTerminal,
                    onTap: onLockTerminal,
                  ),
          ),
          _SessionActionTile(
            key: const ValueKey<String>('session-action-supervisor'),
            icon: LucideIcons.userCog,
            label: context.strings.register.supervisorEod,
            badgeCount: exceptionCount,
            onTap: onOpenSupervisorConsole,
          ),
          _SessionActionTile(
            key: const ValueKey<String>('session-action-diagnostics'),
            icon: LucideIcons.heartPulse,
            label: context.strings.register.systemDiagnostics,
            onTap: onOpenDiagnostics,
          ),
          if (showChaosEntry) ...<Widget>[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: Spacing.xs),
              child: Divider(height: 1, color: PosColors.outlineVariant),
            ),
            _SessionActionTile(
              key: const ValueKey<String>('session-action-chaos'),
              icon: LucideIcons.flaskConical,
              label: 'Chaos Fault Console',
              onTap: chaosCallback,
            ),
          ],
        ],
      ),
    );
  }
}
