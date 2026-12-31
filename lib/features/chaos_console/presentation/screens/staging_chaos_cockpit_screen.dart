import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_ios_switch.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';

class StagingChaosCockpitScreen extends StatelessWidget {
  const StagingChaosCockpitScreen({
    required this.armedFaults,
    required this.fsmLogLines,
    required this.onBackToRegister,
    required this.onToggleFault,
    required this.onClearAllFaults,
    required this.onResetSandboxDb,
    super.key,
  });

  static const List<String> faultCatalog = <String>[
    'Charge Timeout',
    'Duplicate Retry Race',
    'Out-of-Order PENDING after PAID',
    'Late QRIS Webhook (+15s)',
    'Early Chip Pull',
    'Multi-Card NFC Clash',
    'Jam Printer Post-Approval',
    'Kill App Before EDC Ack',
    'Concurrent Wallet Spend Race',
    'Split-Tender Leg 2 Decline',
    'EOD Batch Mismatch',
    'Clock Skew +2h',
    'Rooted / SIM Swap Signal',
    'Mid-Flight KYC Freeze',
    'Forced App Update Mid-Payment',
  ];

  static const Map<String, String> faultDescriptions = <String, String>{
    'Charge Timeout': 'Simulates a payment request hanging until it times out.',
    'Duplicate Retry Race': 'Simulates two identical charge attempts arriving at the same time.',
    'Out-of-Order PENDING after PAID':
        'Simulates a stale pending update arriving after payment succeeded.',
    'Late QRIS Webhook (+15s)':
        'Simulates a QRIS payment confirmation arriving 15 seconds after expiry.',
    'Early Chip Pull': 'Simulates the customer removing a chip card before reading completes.',
    'Multi-Card NFC Clash': 'Simulates two contactless cards tapped on the reader at once.',
    'Jam Printer Post-Approval': 'Simulates a receipt printer jam right after payment is approved.',
    'Kill App Before EDC Ack':
        'Simulates the app closing before confirming the card terminal result.',
    'Concurrent Wallet Spend Race':
        'Simulates two simultaneous charges against the same wallet balance.',
    'Split-Tender Leg 2 Decline': 'Simulates the second payment declining during a split payment.',
    'EOD Batch Mismatch': 'Simulates a difference between register totals and settlement totals.',
    'Clock Skew +2h': 'Simulates the device clock running 2 hours ahead of server time.',
    'Rooted / SIM Swap Signal': 'Simulates a tampered device or changed SIM security alert.',
    'Mid-Flight KYC Freeze': 'Simulates a merchant account freeze triggered during a payment.',
    'Forced App Update Mid-Payment':
        'Simulates a required app update prompt appearing during checkout.',
  };

  final Set<String> armedFaults;
  final List<String> fsmLogLines;
  final VoidCallback onBackToRegister;
  final void Function(String faultName, {required bool armed}) onToggleFault;
  final VoidCallback onClearAllFaults;
  final VoidCallback onResetSandboxDb;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const PosCalloutBanner(
            key: ValueKey<String>('chaos-staging-guard-banner'),
            tone: CalloutTone.warning,
            title: 'STAGING / CHAOS MODE ONLY · DISABLED IN PRODUCTION',
            message: 'Simulated test environment · No real charges',
          ),
          const SizedBox(height: Spacing.sm),
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.sm,
            children: <Widget>[
              PosSecondaryButton(
                key: const ValueKey<String>('chaos-back-register-btn'),
                label: 'Register',
                leadingIcon: LucideIcons.arrowLeft,
                onPressed: onBackToRegister,
              ),
              PosSecondaryButton(
                key: const ValueKey<String>('chaos-clear-all-btn'),
                label: 'Clear All Faults',
                onPressed: onClearAllFaults,
              ),
              PosSecondaryButton(
                key: const ValueKey<String>('chaos-reset-db-btn'),
                label: 'Reset Sandbox DB',
                onPressed: onResetSandboxDb,
              ),
            ],
          ),
          const SizedBox(height: Spacing.md),
          PosSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Simulated Faults (${armedFaults.length}/15 Active)',
                  style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                ),
                const SizedBox(height: Spacing.xs),
                for (final fault in faultCatalog)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                fault,
                                style: PosTypography.bodyMd.copyWith(
                                  color: PosColors.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: Spacing.xxs),
                              Text(
                                faultDescriptions[fault] ?? '',
                                style: PosTypography.labelMd.copyWith(
                                  color: PosColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: Spacing.sm),
                        PosIosSwitch(
                          key: ValueKey<String>('chaos-toggle-$fault'),
                          value: armedFaults.contains(fault),
                          tone: SwitchTone.warning,
                          semanticLabel: 'Toggle $fault fault',
                          onChanged: (next) => onToggleFault(fault, armed: next),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.md),
          PosInsetContainer(
            hasBorder: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Event Log',
                  style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                ),
                const SizedBox(height: Spacing.xs),
                if (fsmLogLines.isEmpty)
                  Text(
                    'No events recorded yet.',
                    style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                  )
                else
                  for (final line in fsmLogLines)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Text(
                        line,
                        style: PosTypography.monoSm.copyWith(color: PosColors.onSurface),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
