import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_countdown_badge.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';

class TerminalLockoutCard extends StatelessWidget {
  const TerminalLockoutCard({
    required this.state,
    required this.onScanSupervisorOverrideQr,
    super.key,
    this.terminalId,
  });

  final PinLockoutState state;
  final VoidCallback onScanSupervisorOverrideQr;
  final String? terminalId;

  @override
  Widget build(BuildContext context) {
    final isHardLockdown = state.isHardLockdown;
    final overrideError = state.overrideError;
    final terminalId = this.terminalId;
    final isCooldown30s = state.tier == PinLockoutTier.cooldown30s;

    final title = isHardLockdown
        ? context.strings.bootShift.terminalLocked
        : isCooldown30s
        ? context.strings.bootShift.tooManyAttempts
        : context.strings.bootShift.terminalLocked;

    final subtitle = isHardLockdown
        ? (terminalId == null
              ? context.strings.bootShift.supervisorQrRequired
              : context.strings.bootShift.supervisorQrRequiredFor(terminalId))
        : isCooldown30s
        ? context.strings.bootShift.waitForTimer
        : context.strings.bootShift.wrongPinsWait;

    return PosSurfaceCard(
      key: const ValueKey<String>('terminal-lockout-card'),
      padding: const EdgeInsets.all(Spacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: PosIconBadge(
              icon: isHardLockdown ? LucideIcons.shieldAlert : LucideIcons.clock,
              tone: isHardLockdown ? IconBadgeTone.criticalSoft : IconBadgeTone.warningSoft,
              size: IconBadgeSize.xl,
              shape: IconBadgeShape.circle,
              animate: true,
              loop: !isHardLockdown,
            ),
          ),
          const SizedBox(height: Spacing.md),
          Text(title, style: PosTypography.headlineMd, textAlign: TextAlign.center),
          const SizedBox(height: Spacing.xs),
          Text(
            subtitle,
            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Spacing.lg),
          if (!isHardLockdown) ...<Widget>[
            Center(
              child: PosCountdownBadge(
                key: const ValueKey<String>('lockout-hero-countdown'),
                remainingMs: state.remainingMs,
                variant: CountdownVariant.hero,
                tone: CountdownTone.critical,
                showHoursWhenNeeded: false,
                semanticLabel: context.strings.bootShift.lockoutRemaining(
                  PosCountdownBadge.formatRemainingMs(
                    state.remainingMs,
                    showHoursWhenNeeded: false,
                  ),
                ),
              ),
            ),
          ] else ...<Widget>[
            if (overrideError != null) ...<Widget>[
              PosCalloutBanner(
                key: const ValueKey<String>('override-error-banner'),
                tone: CalloutTone.critical,
                title: context.strings.bootShift.overrideRejected,
                message: context.strings.notices.text(overrideError),
                isLiveRegion: true,
              ),
              const SizedBox(height: Spacing.lg),
            ],
            PosPrimaryButton(
              key: const ValueKey<String>('scan-supervisor-override-btn'),
              label: context.strings.bootShift.scanOverrideQr,
              onPressed: onScanSupervisorOverrideQr,
            ),
          ],
        ],
      ),
    );
  }
}
