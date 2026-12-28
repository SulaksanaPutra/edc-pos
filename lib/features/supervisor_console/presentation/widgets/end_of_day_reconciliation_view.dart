import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/responsive_scaffold.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';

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
      padding: const EdgeInsets.all(Spacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = ResponsiveScaffold.isTabletWidth(constraints.maxWidth);
          final kpiCards = <Widget>[
            _SourceSummaryCard(label: 'Register Total', amountMinor: localWalTotalMinor),
            _SourceSummaryCard(label: 'Card Terminal Total', amountMinor: edcBatchTotalMinor),
            _SourceSummaryCard(label: 'Bank Settlement Total', amountMinor: acquirerTotalMinor),
          ];

          final cashDrawerCard = InsetContainer(
            hasBorder: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Cash Drawer Verification',
                  style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                ),
                const SizedBox(height: Spacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Expected Cash',
                      style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                    ),
                    CurrencyText(
                      amountMinor: expectedCashMinor,
                      style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Counted Cash',
                      style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                    ),
                    CurrencyText(
                      amountMinor: countedCashMinor,
                      style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Difference',
                      style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                    ),
                    CurrencyText(
                      amountMinor: cashDeltaMinor,
                      style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                    ),
                  ],
                ),
              ],
            ),
          );

          final matchBanner = CalloutBanner(
            key: const ValueKey<String>('eod-reconciliation-banner'),
            tone: cleanMatch ? CalloutTone.success : CalloutTone.warning,
            title: cleanMatch ? 'Totals Match' : 'Totals Do Not Match',
            message: cleanMatch
                ? 'Register, card terminal, and bank settlement totals match.'
                : 'Missing references: ${missingRrns.isEmpty ? 'None' : missingRrns.join(', ')}. Supervisor approval required.',
          );

          final settleButton = PrimaryButton(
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
                    const SizedBox(width: Spacing.md),
                    Expanded(child: kpiCards[1]),
                    const SizedBox(width: Spacing.md),
                    Expanded(child: kpiCards[2]),
                  ],
                )
              else
                Wrap(spacing: Spacing.sm, runSpacing: Spacing.sm, children: kpiCards),
              const SizedBox(height: Spacing.md),
              if (isTablet)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: cashDrawerCard),
                    const SizedBox(width: Spacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          matchBanner,
                          const SizedBox(height: Spacing.md),
                          settleButton,
                        ],
                      ),
                    ),
                  ],
                )
              else ...<Widget>[
                matchBanner,
                const SizedBox(height: Spacing.md),
                cashDrawerCard,
                const SizedBox(height: Spacing.md),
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
      child: SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant)),
            const SizedBox(height: Spacing.xs),
            CurrencyText(
              amountMinor: amountMinor,
              style: PosTypography.headlineMd.copyWith(color: PosColors.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}
