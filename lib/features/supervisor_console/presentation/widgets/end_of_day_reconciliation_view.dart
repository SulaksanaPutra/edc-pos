import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:flutter/material.dart';

/// Supervisor Console Tab 3: End-of-Day 3-Way Reconciliation UI (Screen 05D, `#80`).
class EndOfDayReconciliationView extends StatelessWidget {
  const EndOfDayReconciliationView({
    required this.batchNumber,
    required this.localWalTotalMinor,
    required this.edcBatchTotalMinor,
    required this.acquirerTotalMinor,
    required this.netVarianceMinor,
    required this.missingRrns,
    required this.expectedCashMinor,
    required this.countedCashMinor,
    required this.canSettleBatch,
    required this.onSettleBatch,
    super.key,
  });

  final int batchNumber;
  final int localWalTotalMinor;
  final int edcBatchTotalMinor;
  final int acquirerTotalMinor;
  final int netVarianceMinor;
  final List<String> missingRrns;
  final int expectedCashMinor;
  final int countedCashMinor;
  final bool canSettleBatch;
  final VoidCallback onSettleBatch;

  @override
  Widget build(BuildContext context) {
    final cashDeltaMinor = countedCashMinor - expectedCashMinor;
    final cleanMatch = netVarianceMinor == 0 && missingRrns.isEmpty && cashDeltaMinor == 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AegisSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth >= AegisSpacing.tabletBreakpoint - 64;
          final kpiCards = <Widget>[
            _SourceSummaryCard(label: 'Register Total', amountMinor: localWalTotalMinor),
            _SourceSummaryCard(label: 'Card Terminal Total', amountMinor: edcBatchTotalMinor),
            _SourceSummaryCard(label: 'Bank Settlement Total', amountMinor: acquirerTotalMinor),
          ];

          final cashDrawerCard = AegisInsetContainer(
            hasBorder: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Cash Drawer Verification',
                  style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                ),
                const SizedBox(height: AegisSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Expected Cash',
                      style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                    ),
                    AegisCurrencyText(
                      amountMinor: expectedCashMinor,
                      style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Counted Cash',
                      style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                    ),
                    AegisCurrencyText(
                      amountMinor: countedCashMinor,
                      style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Difference',
                      style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                    ),
                    AegisCurrencyText(
                      amountMinor: cashDeltaMinor,
                      style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                    ),
                  ],
                ),
              ],
            ),
          );

          final matchBanner = AegisCalloutBanner(
            key: const ValueKey<String>('eod-reconciliation-banner'),
            tone: cleanMatch ? AegisCalloutTone.success : AegisCalloutTone.warning,
            title: cleanMatch ? 'Totals Match' : 'Totals Do Not Match',
            message: cleanMatch
                ? 'Register, card terminal, and bank settlement totals match.'
                : 'Missing references: ${missingRrns.isEmpty ? 'None' : missingRrns.join(', ')}. Supervisor approval required.',
          );

          final settleButton = AegisPrimaryButton(
            key: const ValueKey<String>('eod-settle-batch-btn'),
            label: 'Close Batch #$batchNumber & End Shift',
            onPressed: canSettleBatch ? onSettleBatch : null,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (isTablet)
                Row(
                  children: <Widget>[
                    Expanded(child: kpiCards[0]),
                    const SizedBox(width: AegisSpacing.md),
                    Expanded(child: kpiCards[1]),
                    const SizedBox(width: AegisSpacing.md),
                    Expanded(child: kpiCards[2]),
                  ],
                )
              else
                Wrap(spacing: AegisSpacing.sm, runSpacing: AegisSpacing.sm, children: kpiCards),
              const SizedBox(height: AegisSpacing.md),
              if (isTablet)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: cashDrawerCard),
                    const SizedBox(width: AegisSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          matchBanner,
                          const SizedBox(height: AegisSpacing.md),
                          settleButton,
                        ],
                      ),
                    ),
                  ],
                )
              else ...<Widget>[
                matchBanner,
                const SizedBox(height: AegisSpacing.md),
                cashDrawerCard,
                const SizedBox(height: AegisSpacing.md),
                settleButton,
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SourceSummaryCard extends StatelessWidget {
  const _SourceSummaryCard({required this.label, required this.amountMinor});

  final String label;
  final int amountMinor;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 160),
      child: AegisSurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
            ),
            const SizedBox(height: AegisSpacing.xs),
            AegisCurrencyText(
              amountMinor: amountMinor,
              style: AegisTypography.headlineMd.copyWith(color: AegisColors.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}
