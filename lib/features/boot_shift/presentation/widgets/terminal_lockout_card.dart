import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_countdown_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';
import 'package:flutter/material.dart';

/// Screen 01D — Unified Terminal Temporarily Locked / Hard Lockdown card.
///
/// Shared across Open Shift (01A), SupervisorElevationModal, and TerminalLockModal.
/// Renders hero [AegisCountdownBadge] for 30s / 5m lockouts and switches
/// to permanent Hard Lockdown with Supervisor Override QR trigger on failure 8.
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
    final isCooldown30s = state.tier == PinLockoutTier.cooldown30s;

    final title = isHardLockdown
        ? 'Terminal Locked'
        : isCooldown30s
        ? 'Too Many Attempts'
        : 'Terminal Locked';

    final subtitle = isHardLockdown
        ? (terminalId == null
              ? 'Supervisor QR required to unlock.'
              : 'Supervisor QR required to unlock ($terminalId).')
        : isCooldown30s
        ? 'Try again when the timer ends.'
        : 'Too many wrong PINs. Try again in 5 minutes.';

    return AegisSurfaceCard(
      key: const ValueKey<String>('terminal-lockout-card'),
      padding: const EdgeInsets.all(AegisSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: AegisIconBadge(
              icon: isHardLockdown ? Icons.gpp_bad_outlined : Icons.lock_clock_outlined,
              tone: isHardLockdown
                  ? AegisIconBadgeTone.criticalSoft
                  : AegisIconBadgeTone.warningSoft,
              size: AegisIconBadgeSize.xl,
              shape: AegisIconBadgeShape.circle,
            ),
          ),
          const SizedBox(height: AegisSpacing.md),
          Text(title, style: AegisTypography.headlineMd, textAlign: TextAlign.center),
          const SizedBox(height: AegisSpacing.xs),
          Text(
            subtitle,
            style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AegisSpacing.lg),
          if (!isHardLockdown) ...<Widget>[
            Center(
              child: AegisCountdownBadge(
                key: const ValueKey<String>('lockout-hero-countdown'),
                remainingMs: state.remainingMs,
                variant: AegisCountdownVariant.hero,
                tone: AegisCountdownTone.critical,
                showHoursWhenNeeded: false,
                semanticLabel:
                    'Lockout time remaining ${AegisCountdownBadge.formatRemainingMs(state.remainingMs, showHoursWhenNeeded: false)}',
              ),
            ),
          ] else ...<Widget>[
            if (overrideError != null) ...<Widget>[
              AegisCalloutBanner(
                key: const ValueKey<String>('override-error-banner'),
                tone: AegisCalloutTone.critical,
                title: 'Override Rejected',
                message: overrideError,
                isLiveRegion: true,
              ),
              const SizedBox(height: AegisSpacing.lg),
            ],
            AegisPrimaryButton(
              key: const ValueKey<String>('scan-supervisor-override-btn'),
              label: 'Scan Override QR',
              onPressed: onScanSupervisorOverrideQr,
            ),
          ],
        ],
      ),
    );
  }
}
