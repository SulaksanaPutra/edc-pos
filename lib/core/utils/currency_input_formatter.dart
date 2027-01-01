import 'package:flutter/services.dart';
import 'package:pos/domain/financial/money_formatter.dart';
import 'package:pos/domain/value_objects/currency.dart';

final class CurrencyInputFormatter extends TextInputFormatter {
  CurrencyInputFormatter(this.currency);

  static const int _maxDigits = 10;
  static final RegExp _nonDigits = RegExp(r'\D');

  final Currency currency;

  static int parseMinor(String text) => int.tryParse(text.replaceAll(_nonDigits, '')) ?? 0;

  static String formatMinor(int minor, Currency currency) =>
      minor > 0 ? MoneyFormatter.formatNumber(minor, currency) : '';

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final minor = parseMinor(newValue.text);
    if ('$minor'.length > _maxDigits) {
      return oldValue;
    }
    final text = formatMinor(minor, currency);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
