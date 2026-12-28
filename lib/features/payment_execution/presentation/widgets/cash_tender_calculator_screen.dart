import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/filter_chip.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/numeric_keypad.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
import 'package:pos/domain/financial/idr_formatter.dart';
import 'package:pos/features/payment_execution/application/cash_rounding_calculator.dart';
import 'package:pos/features/payment_execution/application/cash_settlement_journal.dart';

class CashTenderCalculatorScreen extends StatefulWidget {
  const CashTenderCalculatorScreen({
    required this.grossSalesMinor,
    required this.taxMinor,
    required this.onCompleteCashPayment,
    this.onBack,
    super.key,
  });

  final int grossSalesMinor;
  final int taxMinor;
  final void Function({
    required int tenderedMinor,
    required int changeDueMinor,
    required CashSettlementJournal journal,
  })
  onCompleteCashPayment;
  final VoidCallback? onBack;

  @override
  State<CashTenderCalculatorScreen> createState() => _CashTenderCalculatorScreenState();
}

class _CashTenderCalculatorScreenState extends State<CashTenderCalculatorScreen> {
  final ValueNotifier<int> _tenderedMinor = ValueNotifier<int>(0);

  int get _exactTotalMinor => widget.grossSalesMinor + widget.taxMinor;

  int get _payableMinor => CashRoundingCalculator.roundHalfToEvenRp50(_exactTotalMinor);

  int get _roundingDeltaMinor => CashRoundingCalculator.roundingDeltaMinor(_exactTotalMinor);

  @override
  void dispose() {
    _tenderedMinor.dispose();
    super.dispose();
  }

  void _appendDigits(String digits) {
    final current = _tenderedMinor.value;
    final nextText = current == 0 ? digits : '$current$digits';
    if (nextText.length > 10) {
      return;
    }
    final parsed = int.tryParse(nextText);
    if (parsed != null) {
      _tenderedMinor.value = parsed;
    }
  }

  void _backspace() {
    _tenderedMinor.value = _tenderedMinor.value ~/ 10;
  }

  void _submit() {
    final tendered = _tenderedMinor.value;
    if (!CashRoundingCalculator.canComplete(
      exactAmountMinor: _exactTotalMinor,
      tenderedMinor: tendered,
    )) {
      return;
    }
    final journal = CashRoundingCalculator.buildJournal(
      grossSalesMinor: widget.grossSalesMinor,
      taxMinor: widget.taxMinor,
    );
    widget.onCompleteCashPayment(
      tenderedMinor: tendered,
      changeDueMinor: tendered - _payableMinor,
      journal: journal,
    );
  }

  @override
  Widget build(BuildContext context) {
    final quickChips = CashRoundingCalculator.quickTenderAmounts(_exactTotalMinor);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= Spacing.tabletBreakpoint;

        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isTablet ? 920 : 540),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Spacing.md),
              child: ValueListenableBuilder<int>(
                valueListenable: _tenderedMinor,
                builder: (context, tendered, _) {
                  final change = tendered - _payableMinor;
                  final canPay = tendered >= _payableMinor;
                  final headerSummary = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Cash Payable',
                              style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_roundingDeltaMinor != 0)
                            DecoratedBox(
                              key: const ValueKey<String>('cash-rounding-delta-pill'),
                              decoration: const BoxDecoration(
                                color: PosColors.surfaceSubtle,
                                borderRadius: Radii.pillRadius,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Spacing.sm,
                                  vertical: Spacing.xs,
                                ),
                                child: Text(
                                  _roundingDeltaMinor > 0
                                      ? 'Rounding +$_roundingDeltaMinor'
                                      : 'Rounding $_roundingDeltaMinor',
                                  style: PosTypography.labelSm.copyWith(color: PosColors.onSurface),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: Spacing.xs),
                      CurrencyText(
                        key: const ValueKey<String>('cash-payable-amount'),
                        amountMinor: _payableMinor,
                        style: PosTypography.displayLg.copyWith(color: PosColors.onSurface),
                      ),
                      const SizedBox(height: Spacing.md),
                      Wrap(
                        spacing: Spacing.xs,
                        runSpacing: Spacing.xs,
                        children: <Widget>[
                          for (var i = 0; i < quickChips.length; i++)
                            PosFilterChip(
                              key: ValueKey<String>('cash-quick-chip-$i'),
                              label: IdrFormatter.format(quickChips[i]),
                              selected: tendered == quickChips[i],
                              size: PosFilterChipSize.compact,
                              onSelected: (_) => _tenderedMinor.value = quickChips[i],
                            ),
                        ],
                      ),
                    ],
                  );

                  final keypad = NumericKeypad(
                    mode: KeypadMode.currencyGrid,
                    spacing: Spacing.sm,
                    onDigitPressed: _appendDigits,
                    onBackspace: _backspace,
                  );
                  final readout = InsetContainer(
                    hasBorder: true,
                    child: Column(
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Cash Tendered',
                                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            CurrencyText(
                              key: const ValueKey<String>('cash-tendered-amount'),
                              amountMinor: tendered,
                              style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                            ),
                          ],
                        ),
                        const SizedBox(height: Spacing.xs),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Change Due',
                                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            CurrencyText(
                              key: const ValueKey<String>('cash-change-due-amount'),
                              amountMinor: change > 0 ? change : 0,
                              style: PosTypography.titleMd.copyWith(
                                color: canPay ? PosColors.onSuccessContainer : PosColors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );

                  final completeBtn = PrimaryButton(
                    key: const ValueKey<String>('cash-complete-btn'),
                    label: 'Complete Cash Payment',
                    onPressed: canPay ? _submit : null,
                  );

                  final backBtn = widget.onBack == null
                      ? null
                      : SecondaryButton(
                          key: const ValueKey<String>('cash-back-btn'),
                          label: 'Back',
                          onPressed: widget.onBack,
                        );

                  if (isTablet) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          flex: 5,
                          child: SurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                headerSummary,
                                const SizedBox(height: Spacing.md),
                                readout,
                                if (backBtn != null) ...<Widget>[
                                  const SizedBox(height: Spacing.md),
                                  backBtn,
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: Spacing.lg),
                        Expanded(
                          flex: 5,
                          child: SurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                keypad,
                                const SizedBox(height: Spacing.md),
                                completeBtn,
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  return SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        headerSummary,
                        const SizedBox(height: Spacing.md),
                        readout,
                        const SizedBox(height: Spacing.md),
                        keypad,
                        const SizedBox(height: Spacing.md),
                        completeBtn,
                        if (backBtn != null) ...<Widget>[
                          const SizedBox(height: Spacing.sm),
                          backBtn,
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
