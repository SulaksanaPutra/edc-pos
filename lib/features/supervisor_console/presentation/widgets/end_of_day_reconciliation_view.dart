import 'package:flutter/material.dart';
import 'package:pos/core/copy/payment_method_labels.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_closing.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_totals.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/cash_drawer_count_card.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/end_of_day_banner.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/end_of_day_source_card.dart';

class EndOfDayReconciliationView extends StatelessWidget {
  const EndOfDayReconciliationView({
    required this.batchNumber,
    required this.totals,
    required this.countedCash,
    required this.openExceptionCount,
    required this.onCountCash,
    required this.onCheckTotalsAgain,
    required this.onCheckPayments,
    required this.onSettleBatch,
    this.isClosing = false,
    this.hasCloseFailed = false,
    super.key,
  });

  static const double _maxContentWidth = 820;

  final int batchNumber;
  final EndOfDayTotals totals;
  final Money? countedCash;
  final int openExceptionCount;
  final bool isClosing;
  final bool hasCloseFailed;
  final VoidCallback onCountCash;
  final VoidCallback onCheckTotalsAgain;
  final VoidCallback onCheckPayments;
  final ValueChanged<EndOfDayClosing> onSettleBatch;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final counted = countedCash;
    final closing = counted == null ? null : EndOfDayClosing(totals: totals, countedCash: counted);
    final canSettle =
        closing != null &&
        !isClosing &&
        openExceptionCount == 0 &&
        totals.heldOrderCount == 0 &&
        totals.unfinishedPaymentCount == 0;
    final cardLabel = strings.common.tender(TenderType.edcCard);
    final bankCard = totals.bankCard;
    final bankDigital = totals.bankDigital;

    return SingleChildScrollView(
      padding: EdgeInsets.all(Spacing.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isTablet =
                  PosResponsiveScaffold.isTabletWidth(constraints.maxWidth) ||
                  constraints.maxWidth >= 600;
              final sourceCards = <Widget>[
                EndOfDaySourceCard(
                  key: const ValueKey<String>('eod-register-total'),
                  title: strings.supervisor.registerTotal,
                  total: totals.cardSales + totals.digitalSales + totals.cashSales,
                  rows: <(String, Money?)>[
                    (cardLabel, totals.cardSales),
                    (strings.supervisor.digitalPayments, totals.digitalSales),
                    (strings.common.tender(TenderType.cash), totals.cashSales),
                  ],
                ),
                EndOfDaySourceCard(
                  key: const ValueKey<String>('eod-terminal-total'),
                  title: strings.supervisor.cardTerminalTotal,
                  total: totals.terminalCard,
                  rows: <(String, Money?)>[(cardLabel, totals.terminalCard)],
                ),
                EndOfDaySourceCard(
                  key: const ValueKey<String>('eod-bank-total'),
                  title: strings.supervisor.bankTotal,
                  total: bankCard == null || bankDigital == null ? null : bankCard + bankDigital,
                  rows: <(String, Money?)>[
                    (cardLabel, bankCard),
                    (strings.supervisor.digitalPayments, bankDigital),
                  ],
                ),
              ];
              final settleButton = PosPrimaryButton(
                key: const ValueKey<String>('eod-settle-batch-btn'),
                label: strings.supervisor.closeBatch(batchNumber),
                isExpanded: !isTablet,
                isLoading: isClosing,
                onPressed: canSettle ? () => onSettleBatch(closing) : null,
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  EndOfDayBanner(
                    totals: totals,
                    closing: closing,
                    openExceptionCount: openExceptionCount,
                    hasCloseFailed: hasCloseFailed,
                  ),
                  if (totals.unfinishedPaymentCount > 0) ...<Widget>[
                    SizedBox(height: Spacing.sm),
                    PosSecondaryButton(
                      key: const ValueKey<String>('eod-check-payments-btn'),
                      label: strings.supervisor.checkPayments,
                      onPressed: onCheckPayments,
                    ),
                  ],
                  if (!totals.hasAllSources) ...<Widget>[
                    SizedBox(height: Spacing.sm),
                    PosSecondaryButton(
                      key: const ValueKey<String>('eod-check-again-btn'),
                      label: strings.supervisor.checkTotalsAgain,
                      onPressed: onCheckTotalsAgain,
                    ),
                  ],
                  SizedBox(height: Spacing.lg),
                  if (isTablet)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: Spacing.md,
                        children: <Widget>[for (final card in sourceCards) Expanded(child: card)],
                      ),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Spacing.sm,
                      children: sourceCards,
                    ),
                  SizedBox(height: Spacing.lg),
                  CashDrawerCountCard(
                    expectedCash: totals.expectedCash,
                    countedCash: counted,
                    onCountCash: isClosing ? null : onCountCash,
                    action: isTablet
                        ? Align(alignment: Alignment.centerRight, child: settleButton)
                        : settleButton,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
