import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/core/utils/digit_entry.dart';
import 'package:pos/domain/financial/money_formatter.dart';

class PosAmountEntryForm extends StatefulWidget {
  const PosAmountEntryForm({
    required this.initialAmountMinor,
    required this.labelText,
    required this.invalidMessage,
    required this.applyLabel,
    this.fieldKey,
    this.applyKey,
    super.key,
  });

  final int? initialAmountMinor;
  final String labelText;
  final String invalidMessage;
  final String applyLabel;
  final Key? fieldKey;
  final Key? applyKey;

  @override
  State<PosAmountEntryForm> createState() => _PosAmountEntryFormState();
}

class _PosAmountEntryFormState extends State<PosAmountEntryForm> {
  static const int _maxDigits = 10;

  final TextEditingController _controller = TextEditingController();
  final ValueNotifier<String?> _validationError = ValueNotifier<String?>(null);
  String _rawDigits = '';

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAmountMinor;
    _rawDigits = initial != null && initial >= 0 ? initial.toString() : '';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncController();
  }

  @override
  void dispose() {
    _controller.dispose();
    _validationError.dispose();
    super.dispose();
  }

  String _formatDigits(String rawDigits) {
    if (rawDigits.isEmpty) {
      return '';
    }
    final parsed = int.tryParse(rawDigits);
    if (parsed == null || parsed < 0) {
      return rawDigits;
    }
    return MoneyFormatter.formatNumber(parsed, context.storeMoney.currency);
  }

  void _syncController() {
    final formatted = _formatDigits(_rawDigits);
    _controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  void _submit() {
    final parsed = int.tryParse(_rawDigits);
    if (parsed == null || parsed < 0) {
      _validationError.value = widget.invalidMessage;
      return;
    }
    Navigator.of(context).pop(parsed);
  }

  void _appendDigits(String digits) {
    final normalized = DigitEntry.append(
      current: _rawDigits,
      digits: digits,
      maxDigits: _maxDigits,
    );
    if (normalized == null) {
      return;
    }
    _rawDigits = normalized;
    _syncController();
    _validationError.value = null;
  }

  void _backspace() {
    if (_rawDigits.isEmpty) {
      return;
    }
    _rawDigits = _rawDigits.substring(0, _rawDigits.length - 1);
    _syncController();
    _validationError.value = null;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: _validationError,
      builder: (BuildContext context, String? errorText, Widget? child) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            PosTextField.currency(
              key: widget.fieldKey,
              controller: _controller,
              labelText: widget.labelText,
              errorText: errorText,
              onSubmitted: (_) => _submit(),
            ),
            SizedBox(height: Spacing.md),
            PosNumericKeypad(
              mode: KeypadMode.currencyGrid,
              spacing: Spacing.sm,
              onDigitPressed: _appendDigits,
              onBackspace: _backspace,
            ),
            SizedBox(height: Spacing.lg),
            Row(
              children: <Widget>[
                Expanded(
                  child: PosSecondaryButton(
                    label: context.strings.common.cancel,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                SizedBox(width: Spacing.md),
                Expanded(
                  child: PosPrimaryButton(
                    key: widget.applyKey,
                    label: widget.applyLabel,
                    enableTapGuard: false,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
