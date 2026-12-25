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
/// Renders hero [AegisCountdownBadge] for 30s / 5m monotonic lockouts and switches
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
        ? 'Terminal Hard Lockdown'
        : isCooldown30s
        ? 'PIN Entry Cooldown Active'
        : 'Terminal Temporarily Locked';

    final subtitle = isHardLockdown
        ? '8 consecutive invalid PIN attempts reached. Entry is permanently locked until a supervisor scans a single-use Override QR.'
        : isCooldown30s
        ? '4 consecutive invalid PIN attempts detected. Please wait for the 30-second monotonic cooldown to finish.'
        : '${state.consecutiveFailures} consecutive invalid PIN attempts detected. Entry is paused for 5 minutes on the monotonic security timer.';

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
            const SizedBox(height: AegisSpacing.md),
            Text(
              'Monotonic security timer active. Changing device clock will not shorten this lockout.',
              style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ] else ...<Widget>[
            AegisCalloutBanner(
              key: const ValueKey<String>('hard-lockdown-banner'),
              tone: AegisCalloutTone.critical,
              title: 'Supervisor Override Required',
              message: terminalId == null
                  ? 'Scan a cryptographically signed single-use Supervisor Override QR to audit and unlock this terminal.'
                  : 'Scan a cryptographically signed single-use Supervisor Override QR issued for $terminalId.',
              isLiveRegion: true,
            ),
            if (overrideError != null) ...<Widget>[
              const SizedBox(height: AegisSpacing.md),
              AegisCalloutBanner(
                key: const ValueKey<String>('override-error-banner'),
                tone: AegisCalloutTone.critical,
                title: 'Override Rejected',
                message: overrideError,
                isLiveRegion: true,
              ),
            ],
            const SizedBox(height: AegisSpacing.lg),
            AegisPrimaryButton(
              key: const ValueKey<String>('scan-supervisor-override-btn'),
              label: 'Scan Supervisor Override QR',
              leadingIcon: Icons.qr_code_scanner_rounded,
              onPressed: onScanSupervisorOverrideQr,
            ),
          ],
        ],
      ),
    );
  }
}
