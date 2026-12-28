import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_numeric_keypad.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_pin_dots.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/open_shift_state.dart';
import 'package:flutter/material.dart';

/// Right pane of Screen 01A handling fatal attestation lockdown, clock skew block,
/// and 6-digit PIN authentication keypad.
class OpenShiftPinPane extends StatelessWidget {
  const OpenShiftPinPane({
    required this.state,
    required this.showCtaInsideCard,
    required this.openShiftCta,
    required this.onDigitPressed,
    required this.onBackspace,
    required this.onClear,
    required this.onToggleRandomize,
    required this.onResyncClock,
    super.key,
  });

  final OpenShiftState state;
  final bool showCtaInsideCard;
  final Widget openShiftCta;
  final ValueChanged<String> onDigitPressed;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onToggleRandomize;
  final VoidCallback onResyncClock;

  @override
  Widget build(BuildContext context) {
    if (state.preFlight.isAttestationFatal) {
      return AegisSurfaceCard(
        padding: const EdgeInsets.all(AegisSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Center(
              child: AegisIconBadge(
                icon: Icons.gpp_bad_outlined,
                tone: AegisIconBadgeTone.criticalSoft,
                size: AegisIconBadgeSize.xl,
              ),
            ),
            const SizedBox(height: AegisSpacing.lg),
            AegisCalloutBanner(
              key: const ValueKey<String>('fatal-attestation-banner'),
              tone: AegisCalloutTone.critical,
              title: 'Security Violation: Tampered Device',
              message:
                  state.preFlight.failureReason ??
                  'Hardware attestation or SIM binding failed. '
                      'Defensive zeroization is active and this terminal is locked.',
              isLiveRegion: true,
            ),
          ],
        ),
      );
    }

    if (state.preFlight.isClockSkewBlocked) {
      return AegisSurfaceCard(
        padding: const EdgeInsets.all(AegisSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Center(
              child: AegisIconBadge(
                icon: Icons.schedule_rounded,
                tone: AegisIconBadgeTone.warningSoft,
                size: AegisIconBadgeSize.xl,
              ),
            ),
            const SizedBox(height: AegisSpacing.lg),
            AegisCalloutBanner(
              key: const ValueKey<String>('clock-skew-banner'),
              tone: AegisCalloutTone.critical,
              title: 'Clock Skew Exceeds Policy (>2.0s)',
              message:
                  'Terminal clock drift is ${state.preFlight.clockDriftMs}ms. '
                  'Resync server clock to unlock authentication.',
              isLiveRegion: true,
              action: AegisSecondaryButton(
                key: const ValueKey<String>('resync-clock-btn'),
                label: 'Resync Server Clock',
                onPressed: onResyncClock,
              ),
            ),
          ],
        ),
      );
    }

    final header = Row(
      children: <Widget>[
        const Expanded(child: Text('Enter 6-Digit Passcode', style: AegisTypography.titleMd)),
        AegisSecondaryButton(
          key: const ValueKey<String>('keypad-shuffle-toggle'),
          label: state.randomizeDigits ? 'Shuffled' : 'Shuffle',
          leadingIcon: Icons.shuffle_rounded,
          onPressed: onToggleRandomize,
        ),
      ],
    );

    final pinEntryContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Center(
          child: AegisPinDots(
            enteredLength: state.enteredPin.length,
            hasError: state.pinError != null,
            errorMessage: state.pinError,
            shakeKey: state.shakeKey,
          ),
        ),
        const SizedBox(height: AegisSpacing.xl),
        Center(
          child: AegisNumericKeypad(
            randomizeDigits: state.randomizeDigits,
            shuffleSeed: state.shuffleSeed,
            onDigitPressed: onDigitPressed,
            onBackspace: onBackspace,
            onClear: onClear,
          ),
        ),
      ],
    );

    return AegisSurfaceCard(
      padding: const EdgeInsets.all(AegisSpacing.xl),
      child: showCtaInsideCard
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                header,
                const SizedBox(height: AegisSpacing.xl),
                pinEntryContent,
                const Spacer(),
                const SizedBox(height: AegisSpacing.xl),
                openShiftCta,
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                header,
                const SizedBox(height: AegisSpacing.xl),
                pinEntryContent,
              ],
            ),
    );
  }
}
