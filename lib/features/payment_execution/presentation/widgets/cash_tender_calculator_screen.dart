import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/features/payment_execution/application/cash_rounding_calculator.dart';
import 'package:aegistill_mpos/features/payment_execution/application/cash_settlement_journal.dart';
import 'package:flutter/material.dart';

/// Canonical Screen 03E Cash Tender & Rp 50 Rounding Calculator (`#64`).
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

  void _clear() {
    _tenderedMinor.value = 0;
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
    final headerSummary = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Cash Payable',
                style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (_roundingDeltaMinor != 0)
              DecoratedBox(
                key: const ValueKey<String>('cash-rounding-delta-pill'),
                decoration: const BoxDecoration(
                  color: AegisColors.surfaceSubtle,
                  borderRadius: AegisRadii.pillRadius,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AegisSpacing.sm,
                    vertical: AegisSpacing.xs,
                  ),
                  child: Text(
                    _roundingDeltaMinor > 0
                        ? 'Rounding +$_roundingDeltaMinor'
                        : 'Rounding $_roundingDeltaMinor',
                    style: AegisTypography.labelSm.copyWith(color: AegisColors.onSurface),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AegisSpacing.xs),
        AegisCurrencyText(
          key: const ValueKey<String>('cash-payable-amount'),
          amountMinor: _payableMinor,
          style: AegisTypography.displayLg.copyWith(color: AegisColors.onSurface),
        ),
        const SizedBox(height: AegisSpacing.md),
        Wrap(
          spacing: AegisSpacing.xs,
          runSpacing: AegisSpacing.xs,
          children: <Widget>[
            for (var i = 0; i < quickChips.length; i++)
              OutlinedButton(
                key: ValueKey<String>('cash-quick-chip-$i'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(88, 48),
                  shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
                  foregroundColor: AegisColors.onSurface,
                ),
                onPressed: () => _tenderedMinor.value = quickChips[i],
                child: AegisCurrencyText(
                  amountMinor: quickChips[i],
                  style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                ),
              ),
          ],
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= AegisSpacing.tabletBreakpoint;

        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isTablet ? 920 : 540),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AegisSpacing.md),
              child: ValueListenableBuilder<int>(
                valueListenable: _tenderedMinor,
                builder: (context, tendered, _) {
                  final change = tendered - _payableMinor;
                  final canPay = tendered >= _payableMinor;
                  final readout = AegisInsetContainer(
                    hasBorder: true,
                    child: Column(
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Cash Tendered',
                                style: AegisTypography.bodyMd.copyWith(
                                  color: AegisColors.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            AegisCurrencyText(
                              key: const ValueKey<String>('cash-tendered-amount'),
                              amountMinor: tendered,
                              style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                            ),
                          ],
                        ),
                        const SizedBox(height: AegisSpacing.xs),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Change Due',
                                style: AegisTypography.bodyMd.copyWith(
                                  color: AegisColors.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            AegisCurrencyText(
                              key: const ValueKey<String>('cash-change-due-amount'),
                              amountMinor: change > 0 ? change : 0,
                              style: AegisTypography.titleMd.copyWith(
                                color: canPay
                                    ? AegisColors.onSuccessContainer
                                    : AegisColors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );

                  final completeBtn = AegisPrimaryButton(
                    key: const ValueKey<String>('cash-complete-btn'),
                    label: 'Complete Cash Payment',
                    onPressed: canPay ? _submit : null,
                  );

                  final backBtn = widget.onBack == null
                      ? null
                      : AegisSecondaryButton(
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
                          child: AegisSurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                headerSummary,
                                const SizedBox(height: AegisSpacing.md),
                                readout,
                                if (backBtn != null) ...<Widget>[
                                  const SizedBox(height: AegisSpacing.md),
                                  backBtn,
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: AegisSpacing.lg),
                        Expanded(
                          flex: 5,
                          child: AegisSurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                _buildKeypad(),
                                const SizedBox(height: AegisSpacing.md),
                                completeBtn,
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  return AegisSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        headerSummary,
                        const SizedBox(height: AegisSpacing.md),
                        readout,
                        const SizedBox(height: AegisSpacing.md),
                        _buildKeypad(),
                        const SizedBox(height: AegisSpacing.md),
                        completeBtn,
                        if (backBtn != null) ...<Widget>[
                          const SizedBox(height: AegisSpacing.sm),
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

  Widget _buildKeypad() {
    const rows = <List<String>>[
      <String>['1', '2', '3'],
      <String>['4', '5', '6'],
      <String>['7', '8', '9'],
      <String>['000', '0', 'C'],
    ];
    return Column(
      children: <Widget>[
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: AegisSpacing.xs),
            child: Row(
              children: <Widget>[
                for (var c = 0; c < row.length; c++) ...<Widget>[
                  if (c > 0) const SizedBox(width: AegisSpacing.xs),
                  Expanded(
                    child: OutlinedButton(
                      key: ValueKey<String>('cash-key-${row[c]}'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
                        foregroundColor: AegisColors.onSurface,
                      ),
                      onPressed: () {
                        final token = row[c];
                        if (token == 'C') {
                          _clear();
                        } else {
                          _appendDigits(token);
                        }
                      },
                      onLongPress: row[c] == 'C' ? _backspace : null,
                      child: Text(
                        row[c],
                        style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
