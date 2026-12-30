import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_pin_dots.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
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
      return PosSurfaceCard(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Semantics(
          key: const ValueKey<String>('fatal-attestation-banner'),
          liveRegion: true,
          child: PosInsetContainer(
            hasBorder: true,
            tone: InsetContainerTone.error,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const PosIconBadge(
                  icon: LucideIcons.shieldAlert,
                  tone: IconBadgeTone.criticalSoft,
                  size: IconBadgeSize.xl,
                  shape: IconBadgeShape.circle,
                  animate: true,
                ),
                const SizedBox(height: Spacing.sm),
                Text(
                  'Security Violation: Tampered Device',
                  style: PosTypography.titleMd.copyWith(color: PosColors.onErrorContainer),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Spacing.xs),
                Text(
                  state.preFlight.failureReason ??
                      'Hardware attestation or SIM binding failed. '
                          'Defensive zeroization is active and this terminal is locked.',
                  style: PosTypography.bodyMd.copyWith(color: PosColors.onErrorContainer),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.preFlight.isClockSkewBlocked) {
      return PosSurfaceCard(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              key: const ValueKey<String>('clock-skew-banner'),
              liveRegion: true,
              child: PosInsetContainer(
                hasBorder: true,
                tone: InsetContainerTone.error,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const PosIconBadge(
                      icon: LucideIcons.clock,
                      tone: IconBadgeTone.criticalSoft,
                      size: IconBadgeSize.xl,
                      shape: IconBadgeShape.circle,
                      animate: true,
                      loop: true,
                    ),
                    const SizedBox(height: Spacing.sm),
                    Text(
                      'Clock Skew Exceeds Policy (>2.0s)',
                      style: PosTypography.titleMd.copyWith(color: PosColors.onErrorContainer),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: Spacing.xs),
                    Text(
                      'Terminal clock drift is ${state.preFlight.clockDriftMs}ms. '
                      'Resync server clock to unlock authentication.',
                      style: PosTypography.bodyMd.copyWith(color: PosColors.onErrorContainer),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Spacing.md),
            PosSecondaryButton(
              key: const ValueKey<String>('resync-clock-btn'),
              label: 'Resync Server Clock',
              onPressed: onResyncClock,
            ),
          ],
        ),
      );
    }

    final header = Row(
      children: <Widget>[
        const Expanded(child: Text('Enter 6-Digit Passcode', style: PosTypography.titleMd)),
        PosSecondaryButton(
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
          child: PosPinDots(
            enteredLength: state.enteredPin.length,
            hasError: state.pinError != null,
            errorMessage: state.pinError,
            shakeKey: state.shakeKey,
          ),
        ),
        const SizedBox(height: Spacing.xl),
        Center(
          child: PosNumericKeypad(
            randomizeDigits: state.randomizeDigits,
            shuffleSeed: state.shuffleSeed,
            onDigitPressed: onDigitPressed,
            onBackspace: onBackspace,
            onClear: onClear,
          ),
        ),
      ],
    );

    return PosSurfaceCard(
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
