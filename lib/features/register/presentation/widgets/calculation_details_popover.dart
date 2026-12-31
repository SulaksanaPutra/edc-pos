import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_anchored_popover.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_ledger_table.dart';
import 'package:pos/core/ui/primitives/pos_text_button.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';

class CalculationDetailsPopover extends StatefulWidget {
  const CalculationDetailsPopover({super.key});

  static Future<void> show({
    required BuildContext context,
    required Rect anchorRect,
    required CartBloc cartBloc,
  }) {
    return PosAnchoredPopover.show<void>(
      context: context,
      anchorRect: anchorRect,
      title: context.strings.register.calculationDetails,
      child: BlocProvider<CartBloc>.value(
        value: cartBloc,
        child: const CalculationDetailsPopover(),
      ),
    );
  }

  @override
  State<CalculationDetailsPopover> createState() => _CalculationDetailsPopoverState();
}

class _CalculationDetailsPopoverState extends State<CalculationDetailsPopover> {
  final ValueNotifier<bool> _showCoaNotifier = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _showCoaNotifier.dispose();
    super.dispose();
  }

  List<LedgerEntryRow> _buildPreviewRows(CartState state) {
    final rows = <LedgerEntryRow>[];
    var seq = 1;
    if (state.totalMinor > 0) {
      rows.add(
        LedgerEntryRow(
          sequence: seq++,
          debitAccount: AccountCode.merchantClearing.wireValue,
          creditAccount: AccountCode.grossSales.wireValue,
          amountMinor: state.totalMinor,
          status: 'PREVIEW',
          cryptographicHash: 'preview-capture',
        ),
      );
    }
    if (state.taxMinor > 0) {
      rows.add(
        LedgerEntryRow(
          sequence: seq++,
          debitAccount: AccountCode.grossSales.wireValue,
          creditAccount: AccountCode.taxPayable.wireValue,
          amountMinor: state.taxMinor,
          status: 'PREVIEW',
          cryptographicHash: 'preview-tax',
        ),
      );
    }
    if (state.mdrMinor > 0) {
      rows.add(
        LedgerEntryRow(
          sequence: seq++,
          debitAccount: AccountCode.mdrExpense.wireValue,
          creditAccount: AccountCode.merchantClearing.wireValue,
          amountMinor: state.mdrMinor,
          status: 'PREVIEW',
          cryptographicHash: 'preview-mdr',
        ),
      );
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final previewRows = _buildPreviewRows(state);
        const serviceFeeMinor = 0;
        final breakdownRows = <Widget>[
          _CalcRow(label: context.strings.common.subtotal, amountMinor: state.subtotalMinor),
          if (state.discountMinor != 0) ...<Widget>[
            _CalcRow(
              label: context.strings.register.discount,
              amountMinor: state.discountMinor,
              isNegative: state.discountMinor > 0,
            ),
            _CalcRow(
              label: context.strings.register.afterDiscount,
              amountMinor: state.netTaxableMinor,
            ),
          ],
          _CalcRow(label: state.pricing.tax.displayLabel, amountMinor: state.taxMinor),
          if (state.depositPaidMinor > 0)
            _CalcRow(
              label: context.strings.register.depositPaid,
              amountMinor: state.depositPaidMinor,
              isNegative: true,
            ),
          if (state.cashRoundingMinor != 0)
            _CalcRow(
              label: context.strings.register.rounding,
              amountMinor: state.cashRoundingMinor,
              showSign: true,
            ),
          if (serviceFeeMinor != 0)
            _CalcRow(label: context.strings.register.serviceFee, amountMinor: serviceFeeMinor),
        ];

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              PosInsetContainer(
                hasBorder: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var i = 0; i < breakdownRows.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: Spacing.sm),
                      breakdownRows[i],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: Spacing.md),
              ValueListenableBuilder<bool>(
                valueListenable: _showCoaNotifier,
                builder: (context, expanded, _) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      PosTextButton(
                        key: const ValueKey<String>('calc-details-coa-toggle'),
                        alignment: Alignment.centerLeft,
                        foregroundColor: PosColors.primary,
                        onPressed: () => _showCoaNotifier.value = !expanded,
                        leadingIcon: expanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                        label: context.strings.register.accountDetails,
                      ),
                      if (expanded) ...<Widget>[
                        const SizedBox(height: Spacing.xs),
                        PosDoubleEntryLedgerTable(
                          key: const ValueKey<String>('calc-details-coa-table'),
                          entries: previewRows,
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CalcRow extends StatelessWidget {
  const _CalcRow({
    required this.label,
    required this.amountMinor,
    this.isNegative = false,
    this.showSign = false,
  });

  final String label;
  final int amountMinor;
  final bool isNegative;
  final bool showSign;

  @override
  Widget build(BuildContext context) {
    final signedAmount = isNegative ? -amountMinor : amountMinor;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(
          child: Text(label, style: PosTypography.labelMd.copyWith(color: PosColors.onSurface)),
        ),
        const SizedBox(width: Spacing.sm),
        PosCurrencyText(
          amountMinor: signedAmount,
          showPlusSign: showSign,
          style: PosTypography.monoSm.copyWith(color: PosColors.onSurface),
        ),
      ],
    );
  }
}
