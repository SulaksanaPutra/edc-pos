import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/core/ui/primitives/numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pin_dots.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_state.dart';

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
      return SurfaceCard(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Center(
              child: IconBadge(
                icon: LucideIcons.shieldAlert,
                tone: IconBadgeTone.criticalSoft,
                size: IconBadgeSize.xl,
              ),
            ),
            const SizedBox(height: Spacing.lg),
            CalloutBanner(
              key: const ValueKey<String>('fatal-attestation-banner'),
              tone: CalloutTone.critical,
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
      return SurfaceCard(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Center(
              child: IconBadge(
                icon: LucideIcons.clock,
                tone: IconBadgeTone.warningSoft,
                size: IconBadgeSize.xl,
              ),
            ),
            const SizedBox(height: Spacing.lg),
            CalloutBanner(
              key: const ValueKey<String>('clock-skew-banner'),
              tone: CalloutTone.critical,
              title: 'Clock Skew Exceeds Policy (>2.0s)',
              message:
                  'Terminal clock drift is ${state.preFlight.clockDriftMs}ms. '
                  'Resync server clock to unlock authentication.',
              isLiveRegion: true,
              action: SecondaryButton(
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
        const Expanded(child: Text('Enter 6-Digit Passcode', style: PosTypography.titleMd)),
        SecondaryButton(
          key: const ValueKey<String>('keypad-shuffle-toggle'),
          label: state.randomizeDigits ? 'Shuffled' : 'Shuffle',
          leadingIcon: LucideIcons.shuffle,
          onPressed: onToggleRandomize,
        ),
      ],
    );

    final pinEntryContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Center(
          child: PinDots(
            enteredLength: state.enteredPin.length,
            hasError: state.pinError != null,
            errorMessage: state.pinError,
            shakeKey: state.shakeKey,
          ),
        ),
        const SizedBox(height: Spacing.xl),
        Center(
          child: NumericKeypad(
            randomizeDigits: state.randomizeDigits,
            shuffleSeed: state.shuffleSeed,
            onDigitPressed: onDigitPressed,
            onBackspace: onBackspace,
            onClear: onClear,
          ),
        ),
      ],
    );

    return SurfaceCard(
      padding: const EdgeInsets.all(Spacing.xl),
      child: showCtaInsideCard
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                header,
                const SizedBox(height: Spacing.xl),
                pinEntryContent,
                const Spacer(),
                const SizedBox(height: Spacing.xl),
                openShiftCta,
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                header,
                const SizedBox(height: Spacing.xl),
                pinEntryContent,
              ],
            ),
    );
  }
}
