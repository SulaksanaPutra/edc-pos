import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/utils/currency_input_formatter.dart';
import 'package:pos/domain/value_objects/money.dart';

class ResellerPartAmountField extends StatefulWidget {
  const ResellerPartAmountField({
    required this.amount,
    required this.total,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  final Money amount;
  final Money total;
  final bool enabled;
  final ValueChanged<Money> onChanged;

  @override
  State<ResellerPartAmountField> createState() => _ResellerPartAmountFieldState();
}

class _ResellerPartAmountFieldState extends State<ResellerPartAmountField> {
  final FocusNode _focusNode = FocusNode();
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.text = CurrencyInputFormatter.formatMinor(
      widget.amount.minor,
      widget.amount.currency,
    );
    _focusNode.addListener(_selectAllOnFocus);
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _selectAllOnFocus() {
    if (_focusNode.hasFocus) {
      _controller.selection = TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.reseller;
    final errorText = !widget.amount.isPositive
        ? strings.partAmountMissing
        : widget.amount >= widget.total
        ? strings.partAmountTooHigh(widget.total.format())
        : null;
    return PosTextField.currencyInput(
      key: const ValueKey<String>('reseller-part-amount'),
      controller: _controller,
      focusNode: _focusNode,
      labelText: strings.payNow,
      errorText: errorText,
      enabled: widget.enabled,
      onChanged: (text) =>
          widget.onChanged(Money(CurrencyInputFormatter.parseMinor(text), widget.total.currency)),
    );
  }
}
