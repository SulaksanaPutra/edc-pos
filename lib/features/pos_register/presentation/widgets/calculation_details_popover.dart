import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_anchored_popover.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_ledger_table.dart';
import 'package:aegistill_mpos/domain/enums/account_code.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Canonical Screen 02C Tax, Rounding & Double-Entry Calculation Details
/// popover (`#49`) anchored to the PPN 11% info trigger in `AegisCartPanel`.
class CalculationDetailsPopover extends StatefulWidget {
  const CalculationDetailsPopover({super.key});

  static Future<void> show({
    required BuildContext context,
    required Rect anchorRect,
    required CartBloc cartBloc,
  }) {
    return AegisAnchoredPopover.show<void>(
      context: context,
      anchorRect: anchorRect,
      title: 'Calculation Details',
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

  List<AegisLedgerEntryRow> _buildPreviewRows(CartState state) {
    final rows = <AegisLedgerEntryRow>[];
    var seq = 1;
    if (state.totalMinor > 0) {
      rows.add(
        AegisLedgerEntryRow(
          sequence: seq++,
          debitAccount: AccountCode.merchantClearing.code,
          creditAccount: AccountCode.grossSales.code,
          amountMinor: state.totalMinor,
          status: 'PREVIEW',
          cryptographicHash: 'preview-capture',
        ),
      );
    }
    if (state.taxMinor > 0) {
      rows.add(
        AegisLedgerEntryRow(
          sequence: seq++,
          debitAccount: AccountCode.grossSales.code,
          creditAccount: AccountCode.taxPayable.code,
          amountMinor: state.taxMinor,
          status: 'PREVIEW',
          cryptographicHash: 'preview-tax',
        ),
      );
    }
    if (state.mdrMinor > 0) {
      rows.add(
        AegisLedgerEntryRow(
          sequence: seq++,
          debitAccount: AccountCode.mdrExpense.code,
          creditAccount: AccountCode.merchantClearing.code,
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

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AegisInsetContainer(
                hasBorder: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _CalcRow(label: 'Subtotal', amountMinor: state.subtotalMinor),
                    const SizedBox(height: AegisSpacing.xs),
                    _CalcRow(
                      label: 'Member Discount (10%)',
                      amountMinor: state.discountMinor,
                      isNegative: state.discountMinor > 0,
                    ),
                    const SizedBox(height: AegisSpacing.xs),
                    _CalcRow(label: 'Net Taxable Subtotal', amountMinor: state.netTaxableMinor),
                    const SizedBox(height: AegisSpacing.xs),
                    _CalcRow(label: "PPN 11% (Banker's)", amountMinor: state.taxMinor),
                    const SizedBox(height: AegisSpacing.xs),
                    _CalcRow(
                      label: 'Cash Rounding (50)',
                      amountMinor: state.cashRoundingMinor,
                      showSign: true,
                    ),
                    const SizedBox(height: AegisSpacing.xs),
                    const _CalcRow(label: 'Merchant Surcharge', amountMinor: 0),
                  ],
                ),
              ),
              const SizedBox(height: AegisSpacing.sm),
              ValueListenableBuilder<bool>(
                valueListenable: _showCoaNotifier,
                builder: (context, expanded, _) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      TextButton.icon(
                        key: const ValueKey<String>('calc-details-coa-toggle'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          alignment: Alignment.centerLeft,
                          foregroundColor: AegisColors.primary,
                        ),
                        onPressed: () => _showCoaNotifier.value = !expanded,
                        icon: Icon(expanded ? Icons.expand_less : Icons.expand_more, size: 20),
                        label: const Text(
                          'View Accounting Mapping',
                          style: AegisTypography.labelLg,
                        ),
                      ),
                      if (expanded) ...<Widget>[
                        const SizedBox(height: AegisSpacing.xs),
                        AegisDoubleEntryLedgerTable(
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
          child: Text(label, style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface)),
        ),
        const SizedBox(width: AegisSpacing.sm),
        AegisCurrencyText(
          amountMinor: signedAmount,
          showPlusSign: showSign,
          style: AegisTypography.monoSm.copyWith(color: AegisColors.onSurface),
        ),
      ],
    );
  }
}
