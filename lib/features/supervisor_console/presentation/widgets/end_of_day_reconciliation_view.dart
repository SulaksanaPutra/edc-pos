import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';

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

  static const double _maxContentWidth = 820;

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
    final isCashBalanced = cashDeltaMinor == 0;
    final differenceTone = isCashBalanced ? InsetContainerTone.success : InsetContainerTone.warning;
    final differenceColor = isCashBalanced
        ? PosColors.onSuccessContainer
        : PosColors.onWarningContainer;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(Spacing.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isTablet =
                  PosResponsiveScaffold.isTabletWidth(constraints.maxWidth) ||
                  constraints.maxWidth >= 600;
              final kpiCards = <Widget>[
                _SourceSummaryCard(
                  label: context.strings.supervisor.registerTotal,
                  amountMinor: localWalTotalMinor,
                ),
                _SourceSummaryCard(
                  label: context.strings.supervisor.cardTerminalTotal,
                  amountMinor: edcBatchTotalMinor,
                ),
                _SourceSummaryCard(
                  label: context.strings.supervisor.bankTotal,
                  amountMinor: acquirerTotalMinor,
                ),
              ];

              final matchBanner = PosCalloutBanner(
                key: const ValueKey<String>('eod-reconciliation-banner'),
                tone: cleanMatch ? CalloutTone.success : CalloutTone.warning,
                title: cleanMatch
                    ? context.strings.supervisor.totalsMatch
                    : context.strings.supervisor.totalsMismatch,
                message: cleanMatch
                    ? context.strings.supervisor.totalsMatchMessage
                    : context.strings.supervisor.missingReferences(
                        missingRrns.isEmpty
                            ? context.strings.supervisor.none
                            : missingRrns.join(', '),
                      ),
              );

              final settleButton = PosPrimaryButton(
                key: const ValueKey<String>('eod-settle-batch-btn'),
                label: context.strings.supervisor.closeBatch(batchNumber),
                isExpanded: !isTablet,
                onPressed: canSettleBatch ? onSettleBatch : null,
              );

              final cashDrawerCard = PosSurfaceCard(
                padding: const EdgeInsets.all(Spacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      context.strings.supervisor.cashDrawer,
                      style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                    ),
                    const SizedBox(height: Spacing.lg),
                    _CashDrawerRow(
                      label: context.strings.supervisor.expectedCash,
                      amountMinor: expectedCashMinor,
                    ),
                    const Divider(color: PosColors.outlineVariant, height: Spacing.section),
                    _CashDrawerRow(
                      label: context.strings.supervisor.countedCash,
                      amountMinor: countedCashMinor,
                    ),
                    const SizedBox(height: Spacing.md),
                    PosInsetContainer(
                      tone: differenceTone,
                      padding: const EdgeInsets.symmetric(
                        horizontal: Spacing.lg,
                        vertical: Spacing.md,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            context.strings.supervisor.difference,
                            style: PosTypography.labelLg.copyWith(color: differenceColor),
                          ),
                          PosCurrencyText(
                            amountMinor: cashDeltaMinor,
                            style: PosTypography.labelLg.copyWith(color: differenceColor),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),
                    if (isTablet)
                      Align(alignment: Alignment.centerRight, child: settleButton)
                    else
                      settleButton,
                  ],
                ),
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  matchBanner,
                  const SizedBox(height: Spacing.lg),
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        kpiCards[0],
                        const SizedBox(height: Spacing.sm),
                        kpiCards[1],
                        const SizedBox(height: Spacing.sm),
                        kpiCards[2],
                      ],
                    ),
                  const SizedBox(height: Spacing.lg),
                  cashDrawerCard,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CashDrawerRow extends StatelessWidget {
  const _CashDrawerRow({required this.label, required this.amountMinor});

  final String label;
  final int amountMinor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(label, style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant)),
        PosCurrencyText(
          amountMinor: amountMinor,
          style: PosTypography.labelLg.copyWith(color: PosColors.onSurface),
        ),
      ],
    );
  }
}

class _SourceSummaryCard extends StatelessWidget {
  const _SourceSummaryCard({required this.label, required this.amountMinor});

  final String label;
  final int amountMinor;

  @override
  Widget build(BuildContext context) {
    return PosSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant)),
          const SizedBox(height: Spacing.xs),
          PosCurrencyText(
            amountMinor: amountMinor,
            style: PosTypography.headlineMd.copyWith(color: PosColors.onSurface),
          ),
        ],
      ),
    );
  }
}
